/*
 * Copyright (c) 2020 Alecaddd (https://alecaddd.com)
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
 * General Public License for more details.
 *
 * You should have received a copy of the GNU General Public
 * License along with this program; if not, write to the
 * Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301 USA
 *
 * Authored by: Alessandro "Alecaddd" Castellani <castellani.ale@gmail.com>
 */

public class Query.Partials.DataBasePanel : Adw.Dialog {
    public weak Query.Window window { get; construct; }

    private Gtk.Label title_label;
    private Adw.EntryRow db_entry_row;
    private Gtk.Stack button_stack;
    private Gtk.Button button_save;
    private Gtk.Button button_edit;
    private Gtk.Button button_cancel;
    private Gtk.Spinner spinner;

    public DataBasePanel (Query.Window main_window) {
        Object (
            title: _("Database"),
            window: main_window,
            content_width: 420,
            content_height: 180
        );
    }

    construct {
        var toolbar_view = new Adw.ToolbarView ();
        var header_bar = new Adw.HeaderBar ();
        header_bar.show_start_title_buttons = false;
        header_bar.show_end_title_buttons = false;
        toolbar_view.add_top_bar (header_bar);

        title_label = new Gtk.Label ("");
        title_label.add_css_class ("heading");
        header_bar.title_widget = title_label;

        button_cancel = new Gtk.Button.with_label (_("Cancel"));
        button_cancel.clicked.connect (() => {
            window.main.database_schema.hide_database_panel ();
        });
        header_bar.pack_start (button_cancel);

        button_save = new Gtk.Button.with_label (_("Save"));
        button_save.add_css_class ("suggested-action");
        button_save.sensitive = false;
        button_save.clicked.connect (() => {
            window.main.database_schema.create_database.begin (db_entry_row.text);
        });

        button_edit = new Gtk.Button.with_label (_("Edit"));
        button_edit.add_css_class ("suggested-action");
        button_edit.sensitive = false;
        button_edit.clicked.connect (() => {
            show_edit_confirmation ();
        });

        spinner = new Gtk.Spinner ();

        button_stack = new Gtk.Stack ();
        button_stack.add_named (button_save, "new");
        button_stack.add_named (button_edit, "edit");
        button_stack.add_named (spinner, "spinner");
        header_bar.pack_end (button_stack);

        var content_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 18);
        content_box.margin_start = content_box.margin_end = content_box.margin_top = content_box.margin_bottom = 24;

        var list_box = new Gtk.ListBox ();
        list_box.add_css_class ("boxed-list");

        db_entry_row = new Adw.EntryRow ();
        db_entry_row.title = _("Database Name");
        db_entry_row.changed.connect (change_sensitivity);

        list_box.append (db_entry_row);
        content_box.append (list_box);

        toolbar_view.content = content_box;
        set_child (toolbar_view);
    }

    private void change_sensitivity () {
        var text_val = db_entry_row.text.strip ();
        button_save.sensitive = text_val != "";
        button_edit.sensitive = text_val != "";
    }

    public void new_database () {
        spinner.stop ();
        button_cancel.sensitive = true;
        title_label.label = _("Create Database");
        db_entry_row.text = "";
        button_stack.visible_child_name = "new";
        db_entry_row.grab_focus ();
    }

    public void edit_database (string name) {
        spinner.stop ();
        button_cancel.sensitive = true;
        title_label.label = _("Edit Database");
        db_entry_row.text = name;
        button_stack.visible_child_name = "edit";
        db_entry_row.grab_focus ();
    }

    private void show_edit_confirmation () {
        var dialog = new Adw.MessageDialog (window, _("Are you sure you want to edit this Database?"), _("This is a dangerous operation and it might cause data loss. A backup before proceeding is recommended."));
        dialog.add_response ("cancel", _("Cancel"));
        dialog.add_response ("proceed", _("Yes, Proceed!"));
        dialog.set_response_appearance ("proceed", Adw.ResponseAppearance.DESTRUCTIVE);
        dialog.default_response = "cancel";

        dialog.response.connect ((response) => {
            if (response == "proceed") {
                button_cancel.sensitive = false;
                spinner.start ();
                button_stack.visible_child_name = "spinner";
                window.main.database_schema.edit_database.begin (db_entry_row.text);
            }
            dialog.close ();
        });
        dialog.present ();
    }
}
