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

public class Query.Layouts.HeaderBar : GLib.Object {
    public weak Query.Window window { get; construct; }

    public Adw.HeaderBar headerbar_widget { get; private set; }
    private Gtk.Button logout_button;
    private Gtk.Button new_db_button;
    private Gtk.Button delete_db_button;
    private Gtk.Button edit_db_button;
    private Gtk.Popover menu_popover;
    private Adw.WindowTitle window_title;
    private Gtk.Separator sep1;
    private Gtk.Separator sep2;

    public bool logged_out { get; set; }

    public string title {
        get { return window_title.title; }
        set { window_title.title = value; }
    }

    public string subtitle {
        get { return window_title.subtitle; }
        set { window_title.subtitle = value; }
    }

    public static string accel_tooltip (string label, string accel) {
        return "%s <b>(%s)</b>".printf (Markup.escape_text (label), Markup.escape_text (accel));
    }

    public HeaderBar (Query.Window main_window) {
        Object (
            window: main_window,
            logged_out: true
        );

        headerbar_widget = new Adw.HeaderBar ();
        headerbar_widget.hexpand = true;
        window_title = new Adw.WindowTitle (APP_NAME, "");
        headerbar_widget.title_widget = window_title;

        build_ui ();
        toggle_logout.begin ();
    }

    private void build_ui () {
        logout_button = header_button ("application-logout");
        logout_button.action_name =
            Query.Services.ActionManager.ACTION_PREFIX
            + Query.Services.ActionManager.ACTION_LOGOUT;
        logout_button.tooltip_markup = accel_tooltip (_("Logout"), "<Control>Escape");

        new_db_button = header_button ("office-database-new");
        new_db_button.tooltip_markup = accel_tooltip (_("Create a new database"), "<Control><Shift>N");
        new_db_button.action_name =
            Query.Services.ActionManager.ACTION_PREFIX
            + Query.Services.ActionManager.ACTION_NEW_DB;

        delete_db_button = header_button ("office-database-remove");
        delete_db_button.tooltip_markup = accel_tooltip (_("Delete database"), "<Control><Shift>D");
        delete_db_button.action_name =
            Query.Services.ActionManager.ACTION_PREFIX
            + Query.Services.ActionManager.ACTION_DELETE_DB;

        edit_db_button = header_button ("office-database-edit");
        edit_db_button.tooltip_markup = accel_tooltip (_("Database properties"), "<Control><Shift>P");
        edit_db_button.action_name =
            Query.Services.ActionManager.ACTION_PREFIX
            + Query.Services.ActionManager.ACTION_EDIT_DB;

        new_db_button.visible = false;
        edit_db_button.visible = false;
        delete_db_button.visible = false;

        var new_window_item = new_menuitem (_("New Window"), "<Control>n");
        new_window_item.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_NEW_WINDOW;

        var new_connection_item = new_menuitem (_("New Connection"), "<Control><Shift>n");
        new_connection_item.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_NEW_CONNECTION;

        var quit_item = new_menuitem (_("Quit"), "<Control>q");
        quit_item.action_name = Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_QUIT;

        var menu_separator = new Gtk.Separator (Gtk.Orientation.HORIZONTAL);
        menu_separator.margin_top = 6;
        menu_separator.margin_bottom = 6;

        var menu_grid = new Gtk.Grid ();
        menu_grid.hexpand = true;
        menu_grid.vexpand = true;
        menu_grid.margin_top = menu_grid.margin_bottom = 6;
        menu_grid.orientation = Gtk.Orientation.VERTICAL;

        menu_grid.attach (new_window_item, 0, 1, 1, 1);
        menu_grid.attach (new_connection_item, 0, 2, 1, 1);
        menu_grid.attach (menu_separator, 0, 3, 1, 1);
        menu_grid.attach (quit_item, 0, 4, 1, 1);

        var open_menu = new Gtk.MenuButton ();
        open_menu.set_icon_name ("open-menu");
        open_menu.tooltip_text = _("Menu");

        menu_popover = new Gtk.Popover ();
        menu_popover.set_child (menu_grid);

        open_menu.popover = menu_popover;
        open_menu.valign = Gtk.Align.CENTER;

        sep1 = headerbar_separator ();
        sep2 = headerbar_separator ();
        sep1.visible = false;
        sep2.visible = false;

        headerbar_widget.pack_start (logout_button);
        headerbar_widget.pack_start (sep1);
        headerbar_widget.pack_start (new_db_button);
        headerbar_widget.pack_start (edit_db_button);
        headerbar_widget.pack_start (sep2);
        headerbar_widget.pack_start (delete_db_button);

        headerbar_widget.pack_end (open_menu);
    }

    private Gtk.Button new_menuitem (string label, string accels) {
        var button = new Gtk.Button.with_label (label);
        button.get_style_context ().add_class ("flat");
        button.halign = Gtk.Align.FILL;
        return button;
    }

    private Gtk.Button header_button (string image) {
        var button = new Gtk.Button.from_icon_name (image);
        button.get_style_context ().add_class ("flat");
        button.valign = Gtk.Align.CENTER;
        button.can_focus = false;

        return button;
    }

    private Gtk.Separator headerbar_separator () {
        var separator = new Gtk.Separator (Gtk.Orientation.VERTICAL);
        separator.get_style_context ().add_class ("headerbar-separator");

        return separator;
    }

    public async void toggle_logout () {
        logged_out = !logged_out;

        logout_button.visible = logged_out;
        sep1.visible = logged_out;

        if (
            window.data_manager != null &&
            window.data_manager.data != null &&
            (
                window.data_manager.data["type"] == "MySQL"
                || window.data_manager.data["type"] == "MariaDB"
            )
        ) {
            new_db_button.visible = logged_out;
            edit_db_button.visible = logged_out;
            delete_db_button.visible = logged_out;
            sep2.visible = logged_out;
        } else {
            new_db_button.visible = false;
            edit_db_button.visible = false;
            delete_db_button.visible = false;
            sep2.visible = false;
        }
    }
}
