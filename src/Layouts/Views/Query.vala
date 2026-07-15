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

public class Query.Layouts.Views.Query : Gtk.Box {
    public weak global::Query.Window window { get; construct; }

    public GtkSource.View query_builder;
    public GtkSource.Buffer buffer;
    public GtkSource.Buffer buffer_copy;
    public GtkSource.StyleSchemeManager style_scheme_manager;
    public Gtk.CssProvider style_provider;
    private Gtk.Revealer error_revealer;
    private Gtk.Label error_message;
    public Gtk.ScrolledWindow scroll_results;
    public Gtk.Spinner spinner;
    public Gtk.Label loading_msg;
    public Gtk.Label result_message;
    public Gtk.Image icon_success;
    public Gtk.Image icon_fail;
    public Gtk.Button run_button;
    public Gtk.MenuButton export_button;
    private string font;
    public string default_font { get; set; }

    GLib.File? file;
    Gda.DataModel? response_data;

    public Gtk.Paned panels;
    public global::Query.Partials.TreeBuilder result_data;

    public signal void update_tab_indicator (bool status);

    public Query (global::Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.VERTICAL,
            window: main_window
        );
    }

    construct {
        default_font = new GLib.Settings ("org.gnome.desktop.interface").get_string ("monospace-font-name");

        panels = new Gtk.Paned (Gtk.Orientation.VERTICAL);
        panels.position = settings.query_area;
        panels.hexpand = true;
        panels.vexpand = true;

        append (panels);

        var scroll = new Gtk.ScrolledWindow ();
        scroll.set_policy (Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC);
        build_query_builder ();
        scroll.set_child (query_builder);

        panels.set_start_child (scroll);
        panels.resize_start_child = false;
        panels.shrink_start_child = false;

        panels.set_end_child (results_view ());
        panels.resize_end_child = true;
        panels.shrink_end_child = false;
    }

    public void use_default_font (bool value) {
        if (!value) {
            return;
        }

        font = default_font;
    }

    public void build_query_builder () {
        var manager = GtkSource.LanguageManager.get_default ();
        style_provider = new Gtk.CssProvider ();
        style_scheme_manager = new GtkSource.StyleSchemeManager ();

        buffer = new GtkSource.Buffer (null);
        buffer.highlight_syntax = true;
        buffer.highlight_matching_brackets = true;
        buffer.language = manager.get_language ("sql");

        query_builder = new GtkSource.View.with_buffer (buffer);
        query_builder.show_line_numbers = true;
        query_builder.highlight_current_line = true;
        query_builder.show_right_margin = false;
        query_builder.wrap_mode = Gtk.WrapMode.WORD;
        query_builder.smart_home_end = GtkSource.SmartHomeEndType.AFTER;

        update_font_style ();
        update_color_style ();
    }

    private string get_current_font_family () {
        return font.substring (0, font.last_index_of (" "));
    }

    private double get_current_font_size () {
        return double.parse (font.substring (font.last_index_of (" ") + 1));
    }

    public void update_font_style () {
        font = global::Query.settings.font;
        use_default_font (global::Query.settings.use_system_font);
        var font_family = get_current_font_family ();
        var font_size = get_current_font_size ().to_string ();

        try {
            style_provider.load_from_data ("
                * {
                    font-family: '%s';
                    font-size: %spx;
                }".printf (font_family, font_size).data);
            query_builder.get_style_context ().add_provider (
                style_provider,
                Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
            );
        } catch (Error e) {
            debug ("Internal error loading session chooser style: %s", e.message);
        }
    }

    public void update_color_style () {
        string scheme_id = global::Query.settings.style_scheme;
        if (scheme_id == "auto" || scheme_id == "") {
            scheme_id = Adw.StyleManager.get_default ().dark ? "Adwaita-dark" : "classic";
        }
        buffer.style_scheme = style_scheme_manager.get_scheme (scheme_id);
    }

    /**
     * Get the text buffer based on user cursor, selection, and semicolon
     */
    public string get_text () {
        Gtk.TextIter start, end;

        // If a portion of text is selected
        if (buffer.get_selection_bounds (out start, out end)) {
            strip_comments (buffer.get_text (start, end, true).strip ());
            return buffer_copy.text.strip ();
        }

        // If there's a semicolon, return the currently highlighted line
        if (buffer.text.contains (";")) {
            buffer.get_selection_bounds (out start, out end);
            start.set_line_offset (0);
            start.backward_find_char (is_semicolon, null);
            if (! start.starts_line ()) {
                start.forward_char ();
            }

            if (end.starts_line ()) {
                end.backward_char ();
            }

            if (!end.ends_line ()) {
                end.forward_to_line_end ();
            }

            end.forward_find_char (is_semicolon, null);

            debug (buffer.get_text (start, end, true).strip ());
            strip_comments (buffer.get_text (start, end, true).strip ());
            return buffer_copy.text.strip ();
        }

        // Return full text
        strip_comments ();
        debug (buffer_copy.text.strip ());
        return buffer_copy.text.strip ();
    }

    /**
     * Remove inline comments (//) and block comments (/*)
     */
    public void strip_comments (string? source_text = null) {
        var text = source_text != null ? source_text : buffer.text;
        buffer_copy = new GtkSource.Buffer (null);
        buffer_copy.set_text (text);

        string[] lines = Regex.split_simple ("""[\r\n]""", text);
        if (lines.length != buffer_copy.get_line_count ()) {
            warning ("Mismatch between line counts when stripping trailing spaces, not continuing");
            return;
        }

        MatchInfo info;
        Gtk.TextIter start_delete, end_delete;
        Regex comments;

        try {
            comments = new Regex ("""\/\*[\s\S]*?\*\/|([^:]|^)\/\/.*$""", 0);
        } catch (RegexError e) {
            critical ("Error while building regex to replace trailing whitespace: %s", e.message);
            return;
        }

        // Find comments line by line
        for (int line_no = 0; line_no < lines.length; line_no++) {
            if (comments.match (lines[line_no], 0, out info)) {
                buffer_copy.get_iter_at_line (out start_delete, line_no);
                start_delete.forward_to_line_end ();
                end_delete = start_delete;
                end_delete.backward_chars (info.fetch (0).length);

                buffer_copy.@delete (ref start_delete, ref end_delete);
            }
        }

        int start_pos, end_pos;

        // Find leftover comment blocks
        if (comments.match (text, 0, out info)) {
            info.fetch_pos (0, out start_pos, out end_pos);
            buffer_copy.get_iter_at_offset (out start_delete, start_pos);
            end_delete = start_delete;
            end_delete.forward_chars (info.fetch (0).length);

            buffer_copy.@delete (ref start_delete, ref end_delete);
        }
    }

    public Gtk.Box results_view () {
        var results_view = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);

        spinner = new Gtk.Spinner ();
        spinner.hexpand = true;
        spinner.halign = Gtk.Align.END;
        spinner.margin_top = spinner.margin_bottom = spinner.margin_start = spinner.margin_end = 10;

        var action_bar = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        action_bar.add_css_class ("library-titlebar");
        action_bar.append (build_loading_msg ());
        action_bar.append (spinner);
        action_bar.append (build_run_button ());

        scroll_results = new Gtk.ScrolledWindow ();
        scroll_results.set_policy (Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC);
        scroll_results.hexpand = true;
        scroll_results.vexpand = true;

        error_revealer = new Gtk.Revealer ();

        var error_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        error_box.add_css_class ("query-error");
        error_box.hexpand = true;
        error_box.margin_top = error_box.margin_bottom = error_box.margin_start = error_box.margin_end = 6;

        error_message = new Gtk.Label ("");
        error_message.wrap = true;
        error_message.margin_top = error_message.margin_bottom = error_message.margin_start = error_message.margin_end = 6;
        error_box.append (error_message);

        error_revealer.set_child (error_box);
        error_revealer.reveal_child = false;

        var info_bar = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        info_bar.add_css_class ("library-toolbar");
        info_bar.append (build_results_msg ());
        info_bar.append (build_export_btn ());

        results_view.append (action_bar);
        results_view.append (error_revealer);
        results_view.append (scroll_results);
        results_view.append (info_bar);

        return results_view;
    }

    public Gtk.Label build_loading_msg () {
        loading_msg = new Gtk.Label (_("Running Query\u2026"));
        loading_msg.halign = Gtk.Align.START;
        loading_msg.margin_top = loading_msg.margin_bottom = loading_msg.margin_start = loading_msg.margin_end = 10;
        loading_msg.hexpand = true;
        loading_msg.wrap = true;
        toggle_loading_msg (false);

        return loading_msg;
    }

    public void toggle_loading_msg (bool toggle) {
        loading_msg.visible = toggle;
    }

    public Gtk.Button build_run_button () {
        run_button = new global::Query.Partials.RunQueryButton ();
        run_button.margin_top = run_button.margin_bottom = run_button.margin_start = run_button.margin_end = 10;
        run_button.action_name = Services.ActionManager.ACTION_PREFIX
            + Services.ActionManager.ACTION_RUN_QUERY;

        return run_button;
    }

    public Gtk.Box build_results_msg () {
        var result_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);

        icon_success = new Gtk.Image.from_icon_name ("emblem-ok-symbolic");
        icon_success.margin_start = 6;
        icon_success.visible = false;

        icon_fail = new Gtk.Image.from_icon_name ("dialog-error-symbolic");
        icon_fail.margin_start = 6;
        icon_fail.visible = false;

        result_message = new Gtk.Label (_("No Results Available"));
        result_message.halign = Gtk.Align.START;
        result_message.margin_top = result_message.margin_bottom = result_message.margin_start = result_message.margin_end = 6;
        result_message.hexpand = true;
        result_message.wrap = true;

        result_box.append (icon_success);
        result_box.append (icon_fail);
        result_box.append (result_message);

        return result_box;
    }

    public void show_result_icon (bool status) {
        update_tab_indicator (status);
        if (status) {
            icon_success.visible = true;
            icon_fail.visible = false;
            return;
        }

        icon_success.visible = false;
        icon_fail.visible = true;
    }

    public Gtk.Widget build_export_btn () {
        var export_image = new Gtk.Image.from_icon_name ("document-save-symbolic");
        export_button = new Gtk.MenuButton ();
        export_button.add_css_class ("flat");
        
        var export_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        export_box.append (export_image);
        export_box.append (new Gtk.Label (_("Export Results")));
        export_button.set_child (export_box);
        export_button.can_focus = false;

        var menu_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 3);
        menu_box.hexpand = true;
        menu_box.vexpand = true;
        menu_box.margin_top = menu_box.margin_bottom = 3;

        var export_csv = new Gtk.Button ();
        export_csv.label = _("Export as CSV");
        export_csv.icon_name = "x-office-spreadsheet-symbolic";
        export_csv.clicked.connect (() => {
            export_results (1);
        });

        var export_text = new Gtk.Button ();
        export_text.label = _("Export as Text");
        export_text.icon_name = "text-x-generic-symbolic";
        export_text.clicked.connect (() => {
            export_results (2);
        });

        menu_box.append (export_csv);
        menu_box.append (export_text);

        var export_menu = new Gtk.Popover ();
        export_menu.set_child (menu_box);

        export_button.popover = export_menu;
        export_button.direction = Gtk.ArrowType.UP;
        export_button.sensitive = false;

        return export_button;
    }

    public void run_query (string query) {
        Gda.Statement statement;
        Gda.Set params;
        try {
            statement = window.main.connection_manager.parse_sql_string (query, out params);
        } catch (GLib.Error ex) {
            on_query_error (ex.message);
            return;
        }

        if (statement == null || params == null) {
            run_query_statement (query, statement, null);
            return;
        }

        for (int i = 0; ; i++) {
            var holder = params.get_nth_holder (i);
            if (holder == null) {
                break;
            }
            debug ("holder #%d is %s type: %s", i, holder.get_id (), holder.get_g_type ().name ());
        }

        var dialog = new global::Query.Widgets.QueryParamsDialog (window, this, query, statement, params);
        dialog.present (window);
    }

    public void run_query_statement (string query, Gda.Statement statement, Gda.Set? params) {
        toggle_loading_msg (true);
        spinner.start ();

        var select_pos = query.down ().index_of ("select", 0);
        var show_pos = query.down ().index_of ("show", 0);
        var pragma_pos = query.down ().index_of ("pragma", 0);
        var explain_pos = query.down ().index_of ("explain", 0);
        var describe_pos = query.down ().index_of ("describe", 0);

        if (select_pos == 0 || show_pos == 0 || pragma_pos == 0 || explain_pos == 0 || describe_pos == 0) {
            select_statement.begin (statement, params, (obj, res) => {
                handle_select_response (select_statement.end (res));
            });
        } else {
            non_select_statement.begin (statement, params, (obj, res) => {
                handle_query_response (non_select_statement.end (res));
            });
        }
    }

    private async Gee.HashMap<Gda.DataModel?, string> select_statement (Gda.Statement statement, Gda.Set? params) {
        return yield window.main.connection_manager.init_silent_select_statement (statement, params);
    }

    public async Gee.HashMap<string?, string> non_select_statement (Gda.Statement statement, Gda.Set? params) {
        return yield window.main.connection_manager.init_silent_statement (statement, params);
    }

    public void handle_select_response (Gee.HashMap<Gda.DataModel?, string> response) {
        foreach (var entry in response.entries) {
            response_data = entry.key;
            on_query_error (entry.value);
        }

        if (response_data == null) {
            toggle_loading_msg (false);
            spinner.stop ();

            result_message.label = _("Unable to process Query!");
            show_result_icon (false);

            export_button.sensitive = false;
            return;
        }

        if (error_revealer.get_reveal_child ()) {
            error_revealer.reveal_child = false;
        }

        if (result_data != null) {
            scroll_results.set_child (null);
            result_data = null;
        }

        result_data = new global::Query.Partials.TreeBuilder (response_data, window);

        toggle_loading_msg (false);
        spinner.stop ();

        result_message.label = _("%d Total Results").printf (response_data.get_n_rows ());
        show_result_icon (true);

        scroll_results.set_child (result_data.column_view);

        export_button.sensitive = response_data.get_n_rows () == 0 ? false : true;
    }

    public void handle_query_response (Gee.HashMap<string?, string> data) {
        string? response = null;
        foreach (var entry in data.entries) {
            response = entry.key;
            on_query_error (entry.value);
        }

        toggle_loading_msg (false);
        spinner.stop ();

        if (result_data != null) {
            scroll_results.set_child (null);
            result_data = null;
        }

        if (response == null) {
            result_message.label = _("Unable to process Query!");
            show_result_icon (false);
            return;
        }

        if (error_revealer.get_reveal_child ()) {
            error_revealer.reveal_child = false;
        }

        if (int.parse (response) > 0) {
            result_message.label = _("Query Successfully Executed! Rows Affected: %s").printf (response);
            show_result_icon (true);
        } else {
            result_message.label = _("Query Executed!");
            show_result_icon (true);
        }

        window.main.database_schema.reload_schema.begin ();

        // Force reset all views to fetch updated data
        window.main.database_view.content.reset.begin ();
        window.main.database_view.relations.reset.begin ();
        window.main.database_view.structure.reset.begin ();
    }

    private void on_query_error (string error) {
        if (error == "") {
            return;
        }

        if (result_data != null) {
            scroll_results.set_child (null);
            result_data = null;
        }

        error_message.label = error;
        error_revealer.reveal_child = true;
    }

    private bool is_semicolon (unichar semicolon) {
        return semicolon.to_string () == ";";
    }

    private void export_results (int type) {
        file = null;

        var save_dialog = new Gtk.FileChooserNative (_("Pick a file"),
                                                     window,
                                                     Gtk.FileChooserAction.SAVE,
                                                     _("_Save"),
                                                     _("_Cancel"));

        save_dialog.modal = true;
        save_dialog.response.connect ((response_id) => {
            switch (response_id) {
                case Gtk.ResponseType.ACCEPT:
                    file = save_dialog.get_file ();
                    save_to_file (type);
                    break;
            }
            save_dialog.destroy ();
        });

        save_dialog.show ();
    }

    private void save_to_file (int type) {
        var options_list = new GLib.SList<Gda.Holder> ();
#if LIBGDA_6_0
        var separator_holder = new Gda.Holder (GLib.Type.STRING, "SEPARATOR");
        var first_line_holder = new Gda.Holder (GLib.Type.BOOLEAN, "NAMES_ON_FIRST_LINE");
        var overwrite_holder = new Gda.Holder (GLib.Type.BOOLEAN, "OVERWRITE");
#else
        var separator_holder = new Gda.Holder (GLib.Type.STRING);
        separator_holder.id = "SEPARATOR";
        var first_line_holder = new Gda.Holder (GLib.Type.BOOLEAN);
        first_line_holder.id = "NAMES_ON_FIRST_LINE";
        var overwrite_holder = new Gda.Holder (GLib.Type.BOOLEAN);
        overwrite_holder.id = "OVERWRITE";
#endif

        try {
            separator_holder.set_value (",");
        } catch (GLib.Error err) {
            window.main.connection_manager.query_warning (err.message);
        }

        try {
            first_line_holder.set_value (true);
        } catch (GLib.Error err) {
            window.main.connection_manager.query_warning (err.message);
        }

        try {
            overwrite_holder.set_value (true);
        } catch (GLib.Error err) {
            window.main.connection_manager.query_warning (err.message);
        }

        options_list.append (separator_holder);
        options_list.append (first_line_holder);
        options_list.append (overwrite_holder);

        var options = new Gda.Set (options_list);

        switch (type) {
            case 1:
                // Export as CSV
                try {
                    response_data.export_to_file (Gda.DataModelIOFormat.TEXT_SEPARATED, file.get_path (), null, null, options);
                }
                catch (GLib.Error err) {
                    window.main.connection_manager.query_warning (err.message);
                }
                break;
            case 2:
                // Export as plain text
                try {
                    response_data.export_to_file (Gda.DataModelIOFormat.TEXT_TABLE, file.get_path (), null, null, options);
                }
                catch (GLib.Error err) {
                    window.main.connection_manager.query_warning (err.message);
                }
                break;
        }
    }
}
