/*
* Copyright (c) 2011-2018 Alecaddd (http://alecaddd.com)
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

public class Query.Layouts.DataBaseView : Gtk.Box {
    public weak Query.Window window { get; construct; }

    public Adw.ViewSwitcher tabs;
    public Adw.ViewStack stack;
    public Query.Layouts.Views.Structure structure;
    public Query.Layouts.Views.Content content;
    public Query.Layouts.Views.Relations relations;
    public Adw.TabView query;

    public Gtk.MenuButton font_style;

    public static string accel_tooltip (string label, string accel) {
        return "%s <b>(%s)</b>".printf (Markup.escape_text (label), Markup.escape_text (accel));
    }

    public DataBaseView (Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.VERTICAL,
            window: main_window
        );
    }

    construct {
        var toolbar = new Gtk.Grid ();
        toolbar.get_style_context ().add_class ("library-titlebar");

        stack = new Adw.ViewStack ();
        structure = new Query.Layouts.Views.Structure (window);
        content = new Query.Layouts.Views.Content (window);
        relations = new Query.Layouts.Views.Relations (window);
        
        // Setup TabBar & TabView for Query Console
        var query_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        var tab_bar = new Adw.TabBar ();
        query = get_query_notebook ();
        tab_bar.view = query;

        var new_tab_btn = new Gtk.Button.from_icon_name ("list-add-symbolic");
        new_tab_btn.clicked.connect (() => {
            create_new_query_tab ();
        });
        tab_bar.end_action_widget = new_tab_btn;

        query_box.append (tab_bar);
        query_box.append (query);

        var page_structure = stack.add_titled (structure, "structure", _("Structure"));
        page_structure.icon_name = "view-list-bullet-symbolic";

        var page_content = stack.add_titled (content, "content", _("Content"));
        page_content.icon_name = "view-grid-symbolic";

        var page_relations = stack.add_titled (relations, "relations", _("Relations"));
        page_relations.icon_name = "insert-link-symbolic";

        var page_query = stack.add_titled (query_box, "query", _("Query"));
        page_query.icon_name = "utilities-terminal-symbolic";

        tabs = new Adw.ViewSwitcher ();
        tabs.stack = stack;
        tabs.margin_top = tabs.margin_bottom = 9;
        tabs.margin_start = 9;

        stack.notify["visible-child"].connect (() => {
            var active_name = stack.visible_child_name;

            if (active_name == "query") {
                font_style.visible = true;
            } else {
                font_style.visible = false;
            }

            if (window.main.database_schema.source_list == null) {
                return;
            }

            var item_selected = window.main.database_schema.source_list.get_selected_row ();

            if (item_selected == null) {
                return;
            }

            // We will need to map custom row details once we refactor DatabaseSchema, 
            // but let's retrieve the name using a tag or name property.
            var name = item_selected.get_child () as Gtk.Label;
            if (name == null) return;
            var table_name = name.label;

            if (active_name == "structure") {
                window.main.database_view.structure.fill (table_name, window.main.database_view.structure.database);
            }

            if (active_name == "content") {
                window.main.database_view.content.fill (table_name, window.main.database_view.content.database, 0); // we will resolve badge later
            }

            if (active_name == "relations") {
                window.main.database_view.relations.fill (table_name, window.main.database_view.relations.database);
            }
        });

        toolbar.attach (tabs, 0, 0, 1, 1);

        var view_options = new Gtk.Grid ();
        view_options.hexpand = true;
        view_options.halign = Gtk.Align.END;
        view_options.valign = Gtk.Align.CENTER;

        // Query View buttons
        var zoom_out_button = new Gtk.Button.from_icon_name ("zoom-out-symbolic");
        zoom_out_button.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_ZOOM_OUT;
        zoom_out_button.tooltip_markup = accel_tooltip (_("Zoom Out"), "<Control>minus");

        var zoom_default_button = new Gtk.Button.with_label (
            "%.0f%%".printf (window.action_manager.get_current_font_size () * 10)
        );
        zoom_default_button.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_ZOOM_DEFAULT;
        zoom_default_button.tooltip_markup = accel_tooltip (_("Zoom 1:1"), "<Control>0");

        var zoom_in_button = new Gtk.Button.from_icon_name ("zoom-in-symbolic");
        zoom_in_button.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_ZOOM_IN;
        zoom_in_button.tooltip_markup = accel_tooltip (_("Zoom In"), "<Control>plus");

        var font_size_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        font_size_box.get_style_context ().add_class ("linked");
        font_size_box.append (zoom_out_button);
        font_size_box.append (zoom_default_button);
        font_size_box.append (zoom_in_button);

        var color_button_white = new Gtk.CheckButton ();
        color_button_white.halign = Gtk.Align.CENTER;
        color_button_white.tooltip_text = _("High Contrast");

        var color_button_white_context = color_button_white.get_style_context ();
        color_button_white_context.add_class ("color-button");
        color_button_white_context.add_class ("color-white");

        var color_button_light = new Gtk.CheckButton ();
        color_button_light.group = color_button_white;
        color_button_light.halign = Gtk.Align.CENTER;
        color_button_light.tooltip_text = _("Solarized Light");

        var color_button_light_context = color_button_light.get_style_context ();
        color_button_light_context.add_class ("color-button");
        color_button_light_context.add_class ("color-light");

        var color_button_dark = new Gtk.CheckButton ();
        color_button_dark.group = color_button_white;
        color_button_dark.halign = Gtk.Align.CENTER;
        color_button_dark.tooltip_text = _("Solarized Dark");

        var color_button_dark_context = color_button_dark.get_style_context ();
        color_button_dark_context.add_class ("color-button");
        color_button_dark_context.add_class ("color-dark");

        var menu_grid = new Gtk.Grid ();
        menu_grid.margin_bottom = 12;
        menu_grid.orientation = Gtk.Orientation.VERTICAL;
        menu_grid.width_request = 200;
        menu_grid.attach (font_size_box, 0, 0, 3, 1);
        menu_grid.attach (color_button_white, 0, 1, 1, 1);
        menu_grid.attach (color_button_light, 1, 1, 1, 1);
        menu_grid.attach (color_button_dark, 2, 1, 1, 1);

        var menu = new Gtk.Popover ();
        menu.set_child (menu_grid);

        font_style = new Gtk.MenuButton ();
        font_style.margin_end = 9;
        font_style.get_style_context ().add_class ("flat");
        font_style.set_icon_name ("font-select-symbolic");
        font_style.tooltip_text = _("Change Text Style");
        font_style.popover = menu;
        font_style.can_focus = false;
        font_style.visible = false;

        view_options.attach (font_style, 0, 0, 1, 1);

        toolbar.attach (view_options, 1, 0, 1, 1);

        stack.hexpand = true;
        stack.vexpand = true;

        this.append (toolbar);
        this.append (stack);

        settings.changed.connect (() => {
            zoom_default_button.label = "%.0f%%".printf (window.action_manager.get_current_font_size () * 10);
        });

        switch (Query.settings.style_scheme) {
            case "high-contrast":
                color_button_white.active = true;
                break;
            case "solarized-light":
                color_button_light.active = true;
                break;
            case "solarized-dark":
                color_button_dark.active = true;
                break;
        }

        color_button_dark.toggled.connect (() => {
            if (color_button_dark.active) {
                Query.settings.style_scheme = "solarized-dark";
                (query.selected_page.child as Layouts.Views.Query).update_color_style ();
            }
        });

        color_button_light.toggled.connect (() => {
            if (color_button_light.active) {
                Query.settings.style_scheme = "solarized-light";
                (query.selected_page.child as Layouts.Views.Query).update_color_style ();
            }
        });

        color_button_white.toggled.connect (() => {
            if (color_button_white.active) {
                Query.settings.style_scheme = "classic";
                (query.selected_page.child as Layouts.Views.Query).update_color_style ();
            }
        });
    }

    private void create_new_query_tab () {
        var new_page = new Query.Layouts.Views.Query (window);
        var new_tab = query.add_page (new_page, null);
        new_tab.title = _("Query %d").printf (query.n_pages);
        new_page.update_tab_indicator.connect ((status) => {
            var icon = status
                ? new ThemedIcon ("process-completed")
                : new ThemedIcon ("process-stop");
            new_tab.icon = icon;
        });
        query.selected_page = new_tab;
    }

    private Adw.TabView get_query_notebook () {
        var tab_view = new Adw.TabView ();
        tab_view.hexpand = true;
        tab_view.vexpand = true;

        var first_page = new Query.Layouts.Views.Query (window);
        var first_tab = tab_view.add_page (first_page, null);
        first_tab.title = _("Query");
        first_page.update_tab_indicator.connect ((status) => {
            var icon = status
                ? new ThemedIcon ("process-completed")
                : new ThemedIcon ("process-stop");
            first_tab.icon = icon;
        });

        tab_view.close_page.connect ((page) => {
            if (tab_view.n_pages == 1) {
                var new_page = new Query.Layouts.Views.Query (window);
                var new_tab = tab_view.add_page (new_page, null);
                new_tab.title = _("Query");
                new_page.update_tab_indicator.connect ((status) => {
                    var icon = status
                        ? new ThemedIcon ("process-completed")
                        : new ThemedIcon ("process-stop");
                    new_tab.icon = icon;
                });
            }
            tab_view.close_page_finish (page, true);
            return true;
        });

        return tab_view;
    }
}
