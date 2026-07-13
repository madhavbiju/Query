/*
* Copyright (c) 2011-2019 Alecaddd (http://alecaddd.com)
*
* This program is free software; you can redistribute it and/or
* modify it under the terms of the GNU General Public
* License as published by the Free Software Foundation; either
* version 2 of the License, or (at your option) any later version.
*
* This program is distributed in the hope that it will be useful,
* but WITHOUT ANY WARRANTY; without even the implied warranty of
* MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
* General Public License for more details.
*
* You should have received a copy of the GNU General Public
* License along with this program; if not, write to the
* Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
* Boston, MA 02110-1301 USA
*
* Authored by: Alessandro "Alecaddd" Castellani <castellani.ale@gmail.com>
*/

public class Query.RowObject : Object {
    public string[] cells { get; set; }
    public string background { get; set; }

    public RowObject (string[] cells, string background = "") {
        this.cells = cells;
        this.background = background;
    }
}

public class Query.Partials.TreeBuilder : Object {
    public weak Query.Window window { get; construct; }
    public Gda.DataModel data { get; construct; }
    public int per_page { get; construct; }
    public int current_page { get; construct; }
    public string? sortby { get; set construct; }
    public string sort { get; set construct; }

    public GLib.ListStore store;
    public string? error_message { get; set; default = null; }
    public string background;
    public int tot_columns;
    private HashTable<Gtk.ColumnViewColumn, string> column_raw_names;

    private string bg_light = "rgba(255,255,255,0.05)";
    private string bg_dark = "rgba(0,0,0,0.05)";

    private Gtk.Popover popover;
    private string cell_content_to_copy = "";

    public Gtk.ColumnView column_view { get; private set; }

    public signal void sortby_column (string column, string direction);

    public TreeBuilder (
        Gda.DataModel response, Query.Window main_window, int per_page = 0, int current_page = 0,
        string? sortby = null, string sort = "ASC"
    ) {
        Object (
            window: main_window,
            data: response,
            per_page: per_page,
            current_page: current_page,
            sortby: sortby,
            sort: sort
        );
    }

    construct {
        column_raw_names = new HashTable<Gtk.ColumnViewColumn, string> (direct_hash, direct_equal);

        column_view = new Gtk.ColumnView (null);
        column_view.hexpand = true;
        column_view.vexpand = true;

        // Use modern Libadwaita/GTK4 visual row styling
        column_view.add_css_class ("striped");
        column_view.show_column_separators = true;
        column_view.show_row_separators = true;

        tot_columns = data.get_n_columns ();

        store = new GLib.ListStore (typeof (Query.RowObject));
        Gda.DataModelIter _iter = data.create_iter ();

        if (per_page != 0 && data.get_n_rows () > per_page) {
            int counter = 1;
            int offset = (per_page * (current_page - 1));

            if (current_page != 0 && offset != 0) {
                _iter.move_to_row ((offset - 1));
            }

            while (counter <= per_page && _iter.move_next ()) {
                var cells = get_row_cells (_iter);
                var bg = _iter.get_row () % 2 == 0 ? bg_light : bg_dark;
                store.append (new Query.RowObject (cells, bg));
                counter++;
            }
        } else {
            while (_iter.move_next ()) {
                var cells = get_row_cells (_iter);
                var bg = _iter.get_row () % 2 == 0 ? bg_light : bg_dark;
                store.append (new Query.RowObject (cells, bg));
            }
        }

        if (error_message != null) {
            window.main.connection_manager.query_warning (error_message);
            error_message = null;
        }

        var selection = new Gtk.SingleSelection (store);
        column_view.set_model (selection);

        setup_interaction ();

        Gtk.ColumnViewColumn? sort_col = null;
        for (int col = 0; col < tot_columns; col++) {
            var raw_title = data.get_column_title (col);
            var title = sanitize_column_title (raw_title);
            int col_idx = col;

            var factory = new Gtk.SignalListItemFactory ();
            factory.setup.connect ((obj) => {
                var list_item = obj as Gtk.ListItem;
                if (list_item == null) return;

                var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                box.margin_start = box.margin_end = 10;
                box.margin_top = box.margin_bottom = 3;
                var label = new Gtk.Label ("");
                label.halign = Gtk.Align.START;
                label.valign = Gtk.Align.CENTER;
                label.hexpand = true;
                box.append (label);

                list_item.child = box;

                // Position and handle right-click clipboard interactions
                var gesture = new Gtk.GestureClick ();
                gesture.button = 3; // Right click
                gesture.pressed.connect ((n_press, x, y) => {
                    var row_obj = list_item.item as Query.RowObject;
                    if (row_obj != null) {
                        cell_content_to_copy = row_obj.cells[col_idx] ?? "";

                        var rect = Gdk.Rectangle ();
                        rect.x = (int) x;
                        rect.y = (int) y;
                        rect.width = 1;
                        rect.height = 1;

                        if (popover.get_parent () != null) {
                            popover.unparent ();
                        }
                        popover.set_parent (box);
                        popover.set_pointing_to (rect);
                        popover.popup ();
                    }
                });
                box.add_controller (gesture);
            });

            factory.bind.connect ((obj) => {
                var list_item = obj as Gtk.ListItem;
                if (list_item == null) return;

                var row_obj = list_item.item as Query.RowObject;
                if (row_obj != null) {
                    var box = list_item.child as Gtk.Box;
                    if (box != null) {
                        var label = box.get_first_child () as Gtk.Label;
                        if (label != null) {
                            label.label = row_obj.cells[col_idx] ?? "";
                        }
                    }
                }
            });

            factory.teardown.connect ((obj) => {
                var list_item = obj as Gtk.ListItem;
                if (list_item != null) {
                    list_item.child = null;
                }
            });

            var view_column = new Gtk.ColumnViewColumn (title, factory);
            column_raw_names.set (view_column, raw_title);
            view_column.resizable = true;
            view_column.expand = true;

            var col_sorter = new Gtk.CustomSorter ((a, b) => {
                // Sorting is executed at database level by reloading the query.
                return 0;
            });
            view_column.sorter = col_sorter;

            column_view.append_column (view_column);

            if (sortby != null && (sortby == raw_title || sortby.replace ("_", "__") == title || sortby == title)) {
                sort_col = view_column;
            }
        }

        if (sort_col != null) {
            Gtk.SortType sort_direction = sort == "ASC" ? Gtk.SortType.ASCENDING : Gtk.SortType.DESCENDING;
            column_view.sort_by_column (sort_col, sort_direction);
        }

        var cv_sorter = column_view.sorter as Gtk.ColumnViewSorter;
        if (cv_sorter != null) {
            cv_sorter.changed.connect ((change) => {
                var col = cv_sorter.get_primary_sort_column ();
                if (col != null) {
                    var order = cv_sorter.get_primary_sort_order ();
                    string sort_direction = order == Gtk.SortType.ASCENDING ? "ASC" : "DESC";
                    string? raw_col_name = column_raw_names.get (col);
                    if (raw_col_name != null) {
                        sortby_column (raw_col_name, sort_direction);
                    } else {
                        sortby_column (col.title.replace ("__", "_"), sort_direction);
                    }
                }
            });
        }

        column_view.activate.connect ((position) => {
            debug ("Row activated: %u", position);
        });
    }

    private string[] get_row_cells (Gda.DataModelIter _iter) {
        var cells = new string[tot_columns];
        for (int i = 0; i < tot_columns; i++) {
            try {
                var raw_value = _iter.get_value_at_e (i);
                if (raw_value.strdup_contents () != "NULL") {
                    Gda.DataHandler handler = Gda.DataHandler.get_default (raw_value.type ());
                    cells[i] = handler.get_str_from_value (raw_value) ?? "";
                } else {
                    cells[i] = "";
                }
            } catch (Error e) {
                cells[i] = "";
                error_message = "%s %s %s %s: %s".printf (_("Error"), e.code.to_string (), _("on Column"), data.get_column_title (i), e.message.to_string ());
            }
        }
        return cells;
    }

    private string sanitize_column_title (string raw_title) {
        if (raw_title == "COLUMN_NAME") return _("Column Name");
        if (raw_title == "ORDINAL_POSITION") return _("Position");
        if (raw_title == "IS_NULLABLE") return _("Nullable");
        if (raw_title == "DATA_TYPE" || raw_title == "COLUMN_TYPE") return _("Data Type");
        if (raw_title == "COLUMN_DEFAULT") return _("Default");
        if (raw_title == "CHARACTER_MAXIMUM_LENGTH") return _("Max Length");
        if (raw_title == "NUMERIC_PRECISION") return _("Precision");
        if (raw_title == "COLUMN_KEY") return _("Key");
        if (raw_title == "EXTRA") return _("Extra");
        if (raw_title == "COLUMN_COMMENT") return _("Comment");
        if (raw_title == "CONSTRAINT_NAME") return _("Constraint");
        if (raw_title == "REFERENCED_COLUMN_NAME") return _("Ref Column");
        if (raw_title == "REFERENCED_TABLE_NAME" || raw_title == "REFERENCED_TABLE") return _("Ref Table");
        if (raw_title == "CHARACTER_SET_NAME") return _("Character Set");
        if (raw_title == "COLLATION_NAME") return _("Collation");

        if (raw_title == raw_title.up () && raw_title.contains ("_")) {
            string[] parts = raw_title.split ("_");
            string result = "";
            foreach (string part in parts) {
                if (part.length == 0) continue;
                string word = part.down ();
                string cap = word.substring (0, 1).up () + word.substring (1);
                if (result != "") {
                    result += " " + cap;
                } else {
                    result = cap;
                }
            }
            if (result != "") return result;
        }

        return raw_title.replace ("_", "__");
    }

    private void setup_interaction () {
        popover = new Gtk.Popover ();
        var button = new Gtk.Button.with_label (_("Copy Cell Content"));
        button.clicked.connect (() => {
            var display = Gdk.Display.get_default ();
            var clipboard = display.get_clipboard ();
            clipboard.set_text (cell_content_to_copy);
            popover.popdown ();
        });
        popover.set_child (button);
    }

    public override void dispose () {
        if (popover != null) {
            if (popover.get_parent () != null) {
                popover.unparent ();
            }
            popover = null;
        }
        base.dispose ();
    }
}
