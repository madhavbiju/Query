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

    public Adw.HeaderBar left_headerbar { get; private set; }
    public Adw.HeaderBar right_headerbar { get; private set; }

    private Gtk.Button logout_button;
    public Query.Widgets.DatabaseSelector database_selector { get; private set; }
    private Gtk.Stack left_center_stack;
    private Gtk.Label title_label;

    private Gtk.MenuButton open_menu;

    public Adw.ViewSwitcher switcher { get; private set; }
    private Gtk.Box pagination_container;
    private Gtk.Box reload_container;

    private bool logged_out = true;

    public string title {
        get { return database_selector.active_db; }
        set { database_selector.update_active_db (value); }
    }

    public static string accel_tooltip (string label, string accel) {
        return "%s <b>(%s)</b>".printf (Markup.escape_text (label), Markup.escape_text (accel));
    }

    public HeaderBar (Query.Window main_window) {
        Object (
            window: main_window
        );

        left_headerbar = new Adw.HeaderBar ();
        left_headerbar.show_start_title_buttons = true;
        left_headerbar.show_end_title_buttons = false;

        right_headerbar = new Adw.HeaderBar ();
        right_headerbar.show_start_title_buttons = false;
        right_headerbar.show_end_title_buttons = true;

        build_left_ui ();
        build_right_ui ();

        toggle_logout ();
    }

    private void build_left_ui () {
        logout_button = header_button ("system-log-out-symbolic");
        logout_button.action_name =
            Query.Services.ActionManager.ACTION_PREFIX
            + Query.Services.ActionManager.ACTION_LOGOUT;
        logout_button.tooltip_markup = accel_tooltip (_("Logout"), "<Control>Escape");

        left_center_stack = new Gtk.Stack ();
        title_label = new Gtk.Label (APP_NAME);
        title_label.add_css_class ("title");

        database_selector = new Query.Widgets.DatabaseSelector ();
        database_selector.database_selected.connect ((db_name) => {
            window.main.database_schema.on_database_changed (db_name);
        });

        left_center_stack.add_named (title_label, "title");
        left_center_stack.add_named (database_selector, "selector");

        left_headerbar.title_widget = left_center_stack;

        open_menu = new Gtk.MenuButton ();
        open_menu.set_icon_name ("open-menu-symbolic");
        open_menu.tooltip_text = _("Menu");
        open_menu.valign = Gtk.Align.CENTER;
        build_menu_model (false);

        left_headerbar.pack_start (logout_button);
        left_headerbar.pack_end (open_menu);
    }

    private void build_right_ui () {
        switcher = new Adw.ViewSwitcher ();
        switcher.policy = Adw.ViewSwitcherPolicy.WIDE;
        right_headerbar.title_widget = null;

        pagination_container = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        reload_container = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);

        right_headerbar.pack_start (pagination_container);
        right_headerbar.pack_end (reload_container);
    }

    public void set_pagination (Gtk.Widget? pagination) {
        Gtk.Widget? child = pagination_container.get_first_child ();
        while (child != null) {
            pagination_container.remove (child);
            child = pagination_container.get_first_child ();
        }
        if (pagination != null) {
            pagination_container.append (pagination);
        }
    }

    public void set_reload (Gtk.Widget? reload) {
        Gtk.Widget? child = reload_container.get_first_child ();
        while (child != null) {
            reload_container.remove (child);
            child = reload_container.get_first_child ();
        }
        if (reload != null) {
            reload_container.append (reload);
        }
    }

    public void toggle_logout () {
        logged_out = !logged_out;

        logout_button.visible = logged_out;

        bool is_mysql_mariadb = (
            window.data_manager != null &&
            window.data_manager.data != null &&
            (
                window.data_manager.data["type"] == "MySQL"
                || window.data_manager.data["type"] == "MariaDB"
            )
        );

        if (logged_out) {
            left_center_stack.visible_child_name = "selector";
            right_headerbar.title_widget = switcher;
        } else {
            left_center_stack.visible_child_name = "title";
            right_headerbar.title_widget = null;
            set_pagination (null);
            set_reload (null);
        }

        build_menu_model (logged_out);
    }

    private void build_menu_model (bool include_db_actions) {
        var menu = new GLib.Menu ();

        var window_section = new GLib.Menu ();
        window_section.append (_("New Window"), Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_NEW_WINDOW);
        window_section.append (_("New Connection"), Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_NEW_CONNECTION);
        menu.append_section (null, window_section);

        if (include_db_actions) {
            bool is_mysql_mariadb = (
                window.data_manager != null &&
                window.data_manager.data != null &&
                (
                    window.data_manager.data["type"] == "MySQL"
                    || window.data_manager.data["type"] == "MariaDB"
                )
            );

            var db_section = new GLib.Menu ();
            if (is_mysql_mariadb) {
                db_section.append (_("Add Database"), Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_NEW_DB);
                db_section.append (_("Database Properties"), Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_EDIT_DB);
                db_section.append (_("Delete Database"), Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_DELETE_DB);
            }
            menu.append_section (null, db_section);
        }

        var quit_section = new GLib.Menu ();
        quit_section.append (_("Quit"), Query.Services.ActionManager.ACTION_PREFIX + Query.Services.ActionManager.ACTION_QUIT);
        menu.append_section (null, quit_section);

        open_menu.menu_model = menu;
    }

    private Gtk.Button header_button (string image) {
        var button = new Gtk.Button.from_icon_name (image);
        button.add_css_class ("flat");
        button.valign = Gtk.Align.CENTER;
        button.can_focus = false;
        return button;
    }
}
