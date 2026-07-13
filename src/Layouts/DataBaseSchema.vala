/*
* Copyright (c) 2017-2020 Alecaddd (https://alecaddd.com)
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

public class Query.Layouts.DataBaseSchema : Gtk.Box {
    public weak Query.Window window { get; construct; }

    private bool reloading { get; set; default = false; }

    public Gtk.Stack stack;
    public Gtk.ScrolledWindow scroll;
    private Gda.DataModel? schema_table;
    public Gtk.ListBox source_list;

    private Gtk.Spinner spinner;
    public Gtk.Revealer revealer;
    public Gtk.SearchEntry search;
    public string search_text;

    private Gtk.Box main_box;
    private Gtk.Revealer main_revealer;
    public Query.Partials.DataBasePanel? db_dialog = null;
    private ulong _row_selected_handler_id = 0;

    public DataBaseSchema (Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.VERTICAL,
            spacing: 0,
            window: main_window
        );
    }

    construct {
        revealer = new Gtk.Revealer ();
        revealer.hexpand = true;
        revealer.reveal_child = false;

        search = new Gtk.SearchEntry ();
        search.placeholder_text = _("Search Tables…");
        search.hexpand = true;
        search.margin_top = search.margin_bottom = search.margin_start = search.margin_end = 9;
        search.search_changed.connect (on_search_tables);
        revealer.set_child (search);

        var tables_header = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        tables_header.margin_top = 12;
        tables_header.margin_bottom = 8;
        tables_header.margin_start = 12;
        tables_header.margin_end = 12;

        var tables_label = new Gtk.Label (_("Tables"));
        tables_label.halign = Gtk.Align.START;
        tables_label.hexpand = true;
        tables_label.add_css_class ("dim-label");

        var add_table_btn = new Gtk.Button.from_icon_name ("list-add-symbolic");
        add_table_btn.add_css_class ("flat");
        add_table_btn.tooltip_text = _("Add Table");
        add_table_btn.sensitive = false;

        var search_toggle_btn = new Gtk.Button.from_icon_name ("edit-find-symbolic");
        search_toggle_btn.add_css_class ("flat");
        search_toggle_btn.tooltip_text = _("Search Tables");
        search_toggle_btn.clicked.connect (toggle_search_tables);

        var actions_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 4);
        actions_box.halign = Gtk.Align.END;
        actions_box.margin_start = 12;
        actions_box.append (add_table_btn);
        actions_box.append (search_toggle_btn);

        tables_header.append (tables_label);
        tables_header.append (actions_box);

        scroll = new Gtk.ScrolledWindow ();
        scroll.hscrollbar_policy = Gtk.PolicyType.NEVER;
        scroll.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
        scroll.vexpand = true;

        spinner = new Gtk.Spinner ();
        spinner.hexpand = true;
        spinner.vexpand = true;
        spinner.halign = Gtk.Align.CENTER;
        spinner.valign = Gtk.Align.CENTER;

        stack = new Gtk.Stack ();
        stack.hexpand = true;
        stack.vexpand = true;
        stack.add_named (scroll, "list");
        stack.add_named (spinner, "spinner");

        main_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        main_box.append (tables_header);
        main_box.append (revealer);
        main_box.append (stack);

        main_revealer = new Gtk.Revealer ();
        main_revealer.reveal_child = true;
        main_revealer.transition_type = Gtk.RevealerTransitionType.CROSSFADE;
        main_revealer.set_child (main_box);

        append (main_revealer);
    }

    public void start_spinner () {
        spinner.start ();
        stack.visible_child_name = "spinner";
    }

    public void stop_spinner () {
        spinner.stop ();
        stack.visible_child_name = "list";
    }

    private async void reset_schema_combo () {
        window.headerbar.database_selector.clear ();
        window.headerbar.database_selector.update_active_db (_("- Select Database -"));
        window.headerbar.database_selector.sensitive = false;
    }

    public void on_database_changed (string db_name) {
        if (db_name == _("- Select Database -") || db_name == "") {
            return;
        }
        start_spinner ();
        init_populate_schema.begin (null);
    }

    public async void init_populate_schema (Gda.DataModel? schema) {
        var database = window.data_manager.data["type"] == "SQLite" ? null : window.headerbar.database_selector.active_db;
        if (database == _("- Select Database -") || database == "") {
            database = null;
        }

        yield populate_schema (database, schema);
    }

    public async void reload_schema () {
        if (reloading) {
            debug ("still loading");
            return;
        }

        reloading = true;
        start_spinner ();

        var schema = yield get_schema ();

        if (schema == null) {
            reloading = false;
            return;
        }

        yield reset_schema_combo ();

        if (window.data_manager.data["type"] == "SQLite") {
            yield init_populate_schema (schema);
            reloading = false;
            return;
        }

        var _iter = schema.create_iter ();

        if (_iter == null) {
            debug ("not a valid iter");
            reloading = false;
            return;
        }

        window.headerbar.database_selector.clear ();
        while (_iter.move_next ()) {
            string db_name = _iter.get_value_at (0).get_string ();
            window.headerbar.database_selector.append_db (db_name);
        }

        if (window.data_manager.data["type"] != "PostgreSQL") {
            window.headerbar.database_selector.sensitive = true;
        }

        if (window.data_manager.data["type"] == "PostgreSQL") {
            window.headerbar.database_selector.select_db ("public");
            yield init_populate_schema (null);
            reloading = false;
            return;
        }

        if (window.data_manager.data["name"] != "") {
            window.headerbar.database_selector.select_db (window.data_manager.data["name"]);
            yield init_populate_schema (null);
        } else {
            stop_spinner ();
        }

        reloading = false;
    }

    public async Gda.DataModel? get_schema () {
        Gda.DataModel? result = null;
        var query = (window.main.connection_manager.db_type as DataBaseType).show_schema ();

        result = yield window.main.connection_manager.init_select_query (query);

        if (result == null) {
            reloading = false;
            yield reset_schema_combo ();
        }

        return result;
    }

    public async void populate_schema (string? database, Gda.DataModel? schema) {
        if (database != null && window.data_manager.data["name"] != database && window.data_manager.data["type"] != "PostgreSQL") {
            window.data_manager.data["name"] = database;
            yield update_connection ();
            return;
        }

        yield clear_views ();

        if (window.data_manager.data["type"] != "SQLite") {
            yield get_schema_table (database);
        } else {
            schema_table = schema;
        }

        if (schema_table == null) {
            stop_spinner ();
            return;
        }

        scroll.set_child (null);

        var content_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 6);

        if (source_list != null && _row_selected_handler_id != 0) {
            SignalHandler.disconnect (source_list, _row_selected_handler_id);
            _row_selected_handler_id = 0;
        }

        source_list = new Gtk.ListBox ();
        source_list.add_css_class ("navigation-sidebar");
        source_list.set_filter_func (source_list_visible_func);

        content_box.append (source_list);

        Gda.DataModelIter _iter = schema_table.create_iter ();
        int top = 0;
        int count = 0;
        while (_iter.move_next ()) {
            var item = new Query.Partials.DataBaseTable (_iter.get_value_at (0).get_string ());

            if (window.data_manager.data["type"] == "SQLite") {
                var table_count = yield get_table_count (item.name);
                Gda.DataModelIter count_iter = table_count.create_iter ();

                while (count_iter.move_next ()) {
                    count = count_iter.get_value_at (0).get_int ();
                    item.badge = count.to_string ();
                }
            } else {
                var raw_val = _iter.get_value_at (1);
                if (raw_val != null) {
                    var content_str = raw_val.strdup_contents ();
                    if (content_str != "NULL" && content_str != "") {
                        count = (int) double.parse (content_str);
                    } else {
                        count = 0;
                    }
                } else {
                    count = 0;
                }
                item.badge = count.to_string ();
            }

            var icon_name = count == 0 ? "table-empty" : "table";
            item.icon = new GLib.ThemedIcon (icon_name);
            item.edited.connect ((new_name) => {
                if (new_name != item.name) {
                    edit_table_name.begin (item.name, new_name);
                }
            });

            source_list.append (item);
            top++;
        }

        scroll.set_child (content_box);

        _row_selected_handler_id = source_list.row_selected.connect (row => {
            if (row == null) {
                return;
            }

            var item = row as Query.Partials.DataBaseTable;

            int table_count = (item.badge != null && item.badge != "") ? int.parse (item.badge) : 0;
            window.main.database_view.structure.fill (item.name, database);
            window.main.database_view.content.fill (item.name, database, table_count);
            window.main.database_view.relations.fill (item.name, database);
        });

        window.main.database_view.structure.database = database;
        window.main.database_view.content.database = database;
        window.main.database_view.relations.database = database;
        stop_spinner ();
    }

    public async void get_schema_table (string database) {
        var query = (window.main.connection_manager.db_type as DataBaseType).show_table_list (database);

        schema_table = yield window.main.connection_manager.init_select_query (query);
    }

    public async Gda.DataModel? get_table_count (string table) {
        var query = (window.main.connection_manager.db_type as DataBaseType).show_table_list (table);

        return yield window.main.connection_manager.init_select_query (query);
    }

    private async void update_connection () {
        if (window.data_manager.data["type"] == "PostgreSQL") {
            return;
        }

        window.headerbar.database_selector.sensitive = false;

        scroll.set_child (null);

        if (window.main.connection_manager.connection != null && window.main.connection_manager.connection.is_opened ()) {
            window.main.connection_manager.connection.clear_events_list ();
            window.main.connection_manager.connection.close ();
        }

        var result = new Gee.HashMap<string, string> ();
        try {
            result = yield window.main.connection_manager.init_connection ();
        } catch (ThreadError e) {
            window.main.connection_manager.query_warning (e.message);
        }

        if (result["status"] == "true") {
            reload_schema.begin ();
        } else {
            window.main.connection_manager.query_warning (result["msg"]);
        }
    }

    private async void edit_table_name (string old_name, string new_name) {
        var query = (window.main.connection_manager.db_type as DataBaseType).edit_table_name (old_name, new_name);

        yield window.main.connection_manager.init_query (query);

        yield reload_schema ();
    }

    public void toggle_search_tables () {
        revealer.reveal_child = ! revealer.get_reveal_child ();
        if (revealer.get_reveal_child ()) {
            search.grab_focus ();
        }

        search.set_text ("");
    }

    public void on_search_tables () {
        search_text = search.get_text ().down ();
        if (source_list != null) {
            source_list.invalidate_filter ();
        }
    }

    private bool source_list_visible_func (Gtk.ListBoxRow row) {
        var item = row as Query.Partials.DataBaseTable;
        if (item == null) {
            return true;
        }

        if (search_text == null || search_text == "") {
            return true;
        }

        return item.name.down ().contains (search_text);
    }

    private async void clear_views () {
        window.main.database_view.content.reset.begin ();
        window.main.database_view.relations.reset.begin ();
        window.main.database_view.structure.reset.begin ();
    }

    public void show_database_panel () {
        if (db_dialog == null) {
            db_dialog = new Query.Partials.DataBasePanel (window);
            db_dialog.new_database ();
            db_dialog.closed.connect (() => {
                db_dialog = null;
            });
            db_dialog.present (window);
        }
    }

    public void hide_database_panel () {
        if (db_dialog != null) {
            db_dialog.close ();
            db_dialog = null;
        }
    }

    public void edit_database_name () {
        if (db_dialog == null) {
            db_dialog = new Query.Partials.DataBasePanel (window);
            db_dialog.edit_database (window.headerbar.database_selector.active_db);
            db_dialog.closed.connect (() => {
                db_dialog = null;
            });
            db_dialog.present (window);
        }
    }

    public async void create_database (string name) {
        var query = (window.main.connection_manager.db_type as DataBaseType).create_database (name);

        var result = yield window.main.connection_manager.init_query (query);

        if (result == null) {
            return;
        }

        yield reload_schema ();

        hide_database_panel ();
    }

    public async void edit_database (string name) {
        var current_db = window.headerbar.database_selector.active_db;

        var query = (window.main.connection_manager.db_type as DataBaseType).create_database (name);

        var result = yield window.main.connection_manager.init_query (query);

        if (result == null) {
            return;
        }

        if (source_list != null) {
            Gtk.Widget? child = source_list.get_first_child ();
            while (child != null) {
                var row = child as Query.Partials.DataBaseTable;
                if (row != null) {
                    var tb_result = yield window.main.connection_manager.init_query (
                        (window.main.connection_manager.db_type as DataBaseType).transfer_table (
                            current_db,
                            row.name,
                            name
                        )
                    );

                    if (tb_result == null) {
                        return;
                    }
                }
                child = child.get_next_sibling ();
            }
        }

        yield window.main.connection_manager.init_query (
            (window.main.connection_manager.db_type as DataBaseType).delete_database (current_db)
        );

        window.data_manager.data["name"] = name;

        yield update_connection ();

        hide_database_panel ();
    }

    public async void delete_database () {
        yield window.main.connection_manager.init_query (
            (window.main.connection_manager.db_type as DataBaseType).delete_database (
                window.headerbar.database_selector.active_db
            )
        );

        yield reload_schema ();

        window.headerbar.database_selector.update_active_db (_("- Select Database -"));
    }
}
