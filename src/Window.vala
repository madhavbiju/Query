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

public class Query.Window : Adw.ApplicationWindow {
    public weak Query.Application app { get; construct; }

    public Query.Layouts.Main main;
    public Query.Layouts.HeaderBar headerbar;
    public Query.Services.ActionManager action_manager;
    public Query.Services.DataManager data_manager;
    public Query.Widgets.ConnectionDialog? connection_dialog = null;

    public Gtk.ShortcutController shortcut_controller { get; construct; }

    public Window (Query.Application query_app) {
        Object (
            application: query_app,
            app: query_app,
            icon_name: Constants.PROJECT_NAME
        );
    }

    construct {
        shortcut_controller = new Gtk.ShortcutController ();
        add_controller (shortcut_controller);

        action_manager = new Query.Services.ActionManager (app, this);
        main = new Query.Layouts.Main (this);
        headerbar = new Query.Layouts.HeaderBar (this);
        data_manager = new Query.Services.DataManager ();

        build_ui ();

        set_default_size (settings.window_width, settings.window_height);

        show_app ();
    }

    public Query.Window get_instance () {
        return this;
    }

    private void build_ui () {
        var toolbar_view = new Adw.ToolbarView ();
        toolbar_view.add_top_bar (headerbar.headerbar_widget);
        toolbar_view.set_content (main);
        set_content (toolbar_view);

        close_request.connect (before_destroy);
    }

    public bool before_destroy () {
        update_status ();
        return false; // Allow the close request to proceed and destroy the window
    }

    private void update_status () {
        int width, height;

        width = get_width ();
        height = get_height ();

        settings.window_width = width;
        settings.window_height = height;
        settings.sidebar_width = main.get_position ();
        if (main.database_view.query.n_pages > 0) {
            settings.query_area =
                (main.database_view.query.selected_page.child as Layouts.Views.Query)
                .panels.get_position ();
        }
    }

    public void show_app () {
        present ();
    }
}
