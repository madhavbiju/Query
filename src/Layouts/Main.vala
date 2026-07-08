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

public class Query.Layouts.Main : Gtk.Box {
    public weak Query.Window window { get; construct; }
    public Query.Services.ConnectionManager? connection_manager { get; set; default = null; }

    public Query.Layouts.Library library;
    public Query.Layouts.DataBaseSchema database_schema;
    public Query.Layouts.Welcome welcome;
    public Query.Layouts.DataBaseView database_view;

    public Gtk.Stack sidebar_stack;
    public Gtk.Stack main_stack;

    private Adw.NavigationSplitView split_view;

    public Main (Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.HORIZONTAL,
            window: main_window
        );
    }

    construct {
        split_view = new Adw.NavigationSplitView ();
        split_view.hexpand = true;
        split_view.vexpand = true;
        append (split_view);

        sidebar_stack = new Gtk.Stack ();
        library = new Query.Layouts.Library (window);
        database_schema = new Query.Layouts.DataBaseSchema (window);
        sidebar_stack.add_named (library, "library");
        sidebar_stack.add_named (database_schema, "database_schema");

        main_stack = new Gtk.Stack ();
        welcome = new Query.Layouts.Welcome (window);
        database_view = new Query.Layouts.DataBaseView (window);
        main_stack.add_named (welcome, "welcome");
        main_stack.add_named (database_view, "database_view");

        build_sidebar ();
        build_main ();
    }

    public void build_sidebar () {
        var toolbar_view = new Adw.ToolbarView ();
        var handle = new Gtk.WindowHandle ();
        handle.set_child (window.headerbar.left_headerbar);
        toolbar_view.add_top_bar (handle);
        toolbar_view.set_content (sidebar_stack);

        var sidebar_page = new Adw.NavigationPage (toolbar_view, "sidebar");
        sidebar_page.tag = "sidebar";
        split_view.sidebar = sidebar_page;
    }

    public void build_main () {
        var toolbar_view = new Adw.ToolbarView ();
        var handle = new Gtk.WindowHandle ();
        handle.set_child (window.headerbar.right_headerbar);
        toolbar_view.add_top_bar (handle);
        toolbar_view.set_content (main_stack);

        var content_page = new Adw.NavigationPage (toolbar_view, "content");
        content_page.tag = "content";
        split_view.content = content_page;
    }

    public int get_position () {
        int width = sidebar_stack.get_allocated_width ();
        return width > 0 ? width : settings.sidebar_width;
    }

    public async void connection_opened (Query.Services.ConnectionManager? cnn_manager) {
        debug ("connection opened");
        connection_manager = cnn_manager;
        var host = cnn_manager.data["host"] != "" ? cnn_manager.data["host"] : "127.0.0.1";

        window.headerbar.toggle_logout.begin ();
        sidebar_stack.set_visible_child_full ("database_schema", Gtk.StackTransitionType.CROSSFADE);
        main_stack.set_visible_child_full ("database_view", Gtk.StackTransitionType.SLIDE_LEFT);

        window.headerbar.title = _("Connected to %s").printf (cnn_manager.data["title"]);
        window.headerbar.subtitle = cnn_manager.data["username"] + "@" + host;

        database_schema.reload_schema.begin ();
    }

    public void connection_closed () {
        if (connection_manager.data["has_ssh"] == "true") {
            debug ("connection manager %p", connection_manager);
            connection_manager.ssh_tunnel_close (Log.FILE + ":" + Log.LINE.to_string ());
        }

        if (connection_manager.connection != null && connection_manager.connection.is_opened ()) {
            connection_manager.connection.clear_events_list ();
            connection_manager.connection.close ();
            connection_manager.connection = null;
        }

        connection_manager = null;
        sidebar_stack.set_visible_child_full ("library", Gtk.StackTransitionType.CROSSFADE);
        main_stack.set_visible_child_full ("welcome", Gtk.StackTransitionType.UNDER_RIGHT);
    }
}
