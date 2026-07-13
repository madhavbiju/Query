/**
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
 * Authored by: Francisco Altoe
 * Authored by: Alessandro "Alecaddd" Castellani <castellani.ale@gmail.com>
 */
public class Query.Widgets.QueryParamsDialog : Adw.Dialog {
    public weak Query.Window window { get; construct; }

    public Query.Layouts.Views.Query parent_view { get; construct; }
    public string query { get; construct; }
    public Gda.Statement statement { get; construct; }
    public Gda.Set params { get; construct; }
    private Gee.ArrayList<Gtk.Widget> entries;

    private Query.Partials.ResponseMessage response_msg;

    public QueryParamsDialog (
        Query.Window? parent,
        Query.Layouts.Views.Query view,
        string query,
        Gda.Statement statement,
        Gda.Set? @params
    ) {
        Object (
            title: _("Query parameters"),
            content_width: 500,
            content_height: 400,
            window: parent,
            parent_view: view,
            query: query,
            statement: statement,
            params: @params
        );
    }

    construct {
        build_content ();
    }

    private void build_content () {
        var toolbar_view = new Adw.ToolbarView ();

        var header_bar = new Adw.HeaderBar ();
        header_bar.show_start_title_buttons = false;
        header_bar.show_end_title_buttons = false;

        var title_widget = new Adw.WindowTitle (_("Query parameters"), "");
        header_bar.title_widget = title_widget;

        var cancel_button = new Gtk.Button.with_label (_("Cancel"));
        cancel_button.clicked.connect (() => {
            close ();
        });
        header_bar.pack_start (cancel_button);

        var run_button = new Query.Partials.RunQueryButton ();
        run_button.clicked.connect (() => {
            run_query ();
        });
        header_bar.pack_end (run_button);

        toolbar_view.add_top_bar (header_bar);

        var content_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);

        var pref_page = new Adw.PreferencesPage ();
        var pref_group = new Adw.PreferencesGroup ();
        pref_group.title = _("Required Parameters");
        pref_page.add (pref_group);

        entries = new Gee.ArrayList<Gtk.Widget> ();

        for (int i = 0; ; i++) {
            Gda.Holder? holder = params.get_nth_holder (i);
            if (holder == null) {
                break;
            }
            var row = entry_for_holder (holder);
            pref_group.add (row);
            entries.add (row);
        }

        content_box.append (pref_page);

        response_msg = new Query.Partials.ResponseMessage ();
        content_box.append (response_msg);

        toolbar_view.content = content_box;
        set_child (toolbar_view);
    }

    private Gtk.Widget entry_for_holder (Gda.Holder holder) {
        Type holder_g_type = holder.get_g_type ();
        if (holder_g_type == Type.BOOLEAN) {
            var switch_row = new Adw.SwitchRow ();
            switch_row.title = holder.get_id ();
            return switch_row;
        } else {
            var entry_row = new Adw.EntryRow ();
            entry_row.title = holder.get_id ();
            return entry_row;
        }
    }

    private bool store_parsed_value (
        bool parse_result,
        Value parsed_value,
        Gda.Holder holder,
        Adw.EntryRow entry
    ) {
        entry.remove_css_class ("error");

        if (!parse_result) {
            entry.add_css_class ("error");
            return false;
        }

        try {
            holder.set_value (parsed_value);
        } catch (Error e) {
            write_response (e.message);
            entry.add_css_class ("error");
            return false;
        }

        return true;
    }

    private bool set_value_for_holder (Gda.Holder holder, Gtk.Widget widget) {
        Type holder_g_type = holder.get_g_type ();
        if (holder_g_type == Type.BOOLEAN) {
            var switch_row = widget as Adw.SwitchRow;
            if (switch_row == null) {
                return false;
            }

            try {
                holder.set_value (switch_row.active);
            } catch (Error ex) {
                return false;
            }

            return true;
        } else {
            var entry = widget as Adw.EntryRow;
            if (entry == null) {
                return false;
            }
            string text = entry.text;

            bool parse_result = true;
            Value parsed_value;

            if (holder_g_type == Type.INT || holder_g_type == Type.UINT) {
                parsed_value = int.parse (text);
            } else if (holder_g_type == Type.FLOAT || holder_g_type == Type.DOUBLE) {
                parsed_value = double.parse (text);
            } else {
                parsed_value = text;
            }

            return store_parsed_value (parse_result, parsed_value, holder, entry);
        }
    }

    private bool get_param_values () {
        bool validation_result = true;
        for (int i = 0; ; i++) {
            Gda.Holder? holder = params.get_nth_holder (i);
            if (holder == null) {
                break;
            }
            validation_result &= set_value_for_holder (holder, entries[i]);
        }

        return validation_result;
    }

    public void run_query () {
        if (!get_param_values ()) {
            return;
        }

        parent_view.run_query_statement (query, statement, params);
        close ();
    }

    private void write_response (string? response_text) {
        response_msg.label = response_text;
    }
}
