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

public class Query.Layouts.DataBaseView : Gtk.Box {
    public weak Query.Window window { get; construct; }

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
        stack = new Adw.ViewStack ();
        structure = new Query.Layouts.Views.Structure (window);
        content = new Query.Layouts.Views.Content (window);
        relations = new Query.Layouts.Views.Relations (window);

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
        page_structure.icon_name = "view-list-symbolic";

        var page_content = stack.add_titled (content, "content", _("Content"));
        page_content.icon_name = "view-grid-symbolic";

        var page_relations = stack.add_titled (relations, "relations", _("Relations"));
        page_relations.icon_name = "insert-link-symbolic";

        var page_query = stack.add_titled (query_box, "query", _("Query"));
        page_query.icon_name = "utilities-terminal-symbolic";

        window.headerbar.switcher.stack = stack;
        window.headerbar.switcher.policy = Adw.ViewSwitcherPolicy.WIDE;

        stack.notify["visible-child"].connect (() => {
            var active_name = stack.visible_child_name;

            window.headerbar.set_pagination (null);
            window.headerbar.set_reload (null);

            if (active_name == "query") {
                font_style.visible = true;
                window.headerbar.set_reload (font_style);
            } else if (active_name == "structure") {
                font_style.visible = false;
                window.headerbar.set_reload (structure.reload_widget);
            } else if (active_name == "content") {
                font_style.visible = false;
                window.headerbar.set_pagination (null);
                window.headerbar.set_reload (content.reload_widget);
            } else if (active_name == "relations") {
                font_style.visible = false;
                window.headerbar.set_reload (relations.reload_widget);
            }

            if (window.main.database_schema.source_list == null) {
                return;
            }

            var item_selected = window.main.database_schema.source_list.get_selected_row () as Query.Partials.DataBaseTable;
            if (item_selected == null) {
                return;
            }

            var table_name = item_selected.name;

            if (active_name == "structure") {
                window.main.database_view.structure.fill (table_name, window.main.database_view.structure.database);
            }

            if (active_name == "content") {
                window.main.database_view.content.fill (table_name, window.main.database_view.content.database, 0);
            }

            if (active_name == "relations") {
                window.main.database_view.relations.fill (table_name, window.main.database_view.relations.database);
            }
        });

        var view_options = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        view_options.hexpand = true;
        view_options.halign = Gtk.Align.END;
        view_options.valign = Gtk.Align.CENTER;

        var zoom_out_button = new Gtk.Button.from_icon_name ("zoom-out-symbolic");
        zoom_out_button.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_ZOOM_OUT;
        zoom_out_button.tooltip_markup = accel_tooltip (_("Zoom Out"), "<Control>minus");
        zoom_out_button.add_css_class ("flat");
        zoom_out_button.add_css_class ("circular");

        var zoom_default_button = new Gtk.Button.with_label (
            "%.0f%%".printf (window.action_manager.get_current_font_size () * 10)
        );
        zoom_default_button.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_ZOOM_DEFAULT;
        zoom_default_button.tooltip_markup = accel_tooltip (_("Zoom 1:1"), "<Control>0");
        zoom_default_button.add_css_class ("flat");
        zoom_default_button.hexpand = true;

        var zoom_in_button = new Gtk.Button.from_icon_name ("zoom-in-symbolic");
        zoom_in_button.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_ZOOM_IN;
        zoom_in_button.tooltip_markup = accel_tooltip (_("Zoom In"), "<Control>plus");
        zoom_in_button.add_css_class ("flat");
        zoom_in_button.add_css_class ("circular");

        var font_size_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 4);
        font_size_box.append (zoom_out_button);
        font_size_box.append (zoom_default_button);
        font_size_box.append (zoom_in_button);

        var color_button_white = new Gtk.CheckButton ();
        color_button_white.halign = Gtk.Align.CENTER;
        color_button_white.tooltip_text = _("High Contrast");

        color_button_white.add_css_class ("color-button");
        color_button_white.add_css_class ("color-white");

        var color_button_light = new Gtk.CheckButton ();
        color_button_light.group = color_button_white;
        color_button_light.halign = Gtk.Align.CENTER;
        color_button_light.tooltip_text = _("Solarized Light");

        color_button_light.add_css_class ("color-button");
        color_button_light.add_css_class ("color-light");

        var color_button_dark = new Gtk.CheckButton ();
        color_button_dark.group = color_button_white;
        color_button_dark.halign = Gtk.Align.CENTER;
        color_button_dark.tooltip_text = _("Solarized Dark");

        color_button_dark.add_css_class ("color-button");
        color_button_dark.add_css_class ("color-dark");

        var color_button_gtk_dark = new Gtk.CheckButton ();
        color_button_gtk_dark.group = color_button_white;
        color_button_gtk_dark.halign = Gtk.Align.CENTER;
        color_button_gtk_dark.tooltip_text = _("Dark");

        color_button_gtk_dark.add_css_class ("color-button");
        color_button_gtk_dark.add_css_class ("color-gtk-dark");

        var color_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 10);
        color_box.halign = Gtk.Align.CENTER;
        color_box.append (color_button_white);
        color_box.append (color_button_light);
        color_box.append (color_button_dark);
        color_box.append (color_button_gtk_dark);

        var zoom_sep = new Gtk.Separator (Gtk.Orientation.HORIZONTAL);

        var menu_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 10);
        menu_box.margin_top = 6;
        menu_box.margin_bottom = 6;
        menu_box.margin_start = 6;
        menu_box.margin_end = 6;
        menu_box.width_request = 180;
        menu_box.append (font_size_box);
        menu_box.append (zoom_sep);
        menu_box.append (color_box);

        var menu = new Gtk.Popover ();
        menu.set_child (menu_box);

        var font_style_icon = new Gtk.Image.from_icon_name ("font-x-generic-symbolic");
        font_style_icon.margin_top = 3;
        font_style_icon.margin_bottom = 3;
        font_style_icon.margin_start = 3;
        font_style_icon.margin_end = 3;

        font_style = new Gtk.MenuButton ();
        font_style.add_css_class ("flat");
        font_style.set_child (font_style_icon);
        font_style.tooltip_text = _("Change Text Style");
        font_style.popover = menu;
        font_style.can_focus = false;
        font_style.visible = false;

        stack.hexpand = true;
        stack.vexpand = true;

        this.append (stack);

        settings.changed.connect (() => {
            zoom_default_button.label = "%.0f%%".printf (window.action_manager.get_current_font_size () * 10);
        });

        string active_scheme = Query.settings.style_scheme;
        if (active_scheme == "auto" || active_scheme == "") {
            active_scheme = Adw.StyleManager.get_default ().dark ? "Adwaita-dark" : "classic";
        }

        switch (active_scheme) {
            case "high-contrast":
            case "classic":
                color_button_white.active = true;
                break;
            case "solarized-light":
                color_button_light.active = true;
                break;
            case "solarized-dark":
                color_button_dark.active = true;
                break;
            case "Adwaita-dark":
            case "oblivion":
                color_button_gtk_dark.active = true;
                break;
        }

        color_button_gtk_dark.toggled.connect (() => {
            if (color_button_gtk_dark.active) {
                Query.settings.style_scheme = "Adwaita-dark";
                (query.selected_page.child as Layouts.Views.Query).update_color_style ();
            }
        });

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
