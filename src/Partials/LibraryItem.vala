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

public class Query.Partials.LibraryItem : Gtk.ListBoxRow {
    public Gee.HashMap<string, string> data { get; set; }
    public Gtk.Label title;
    public Gdk.RGBA color;

    public Gtk.Revealer main_revealer;
    private Gtk.Revealer motion_revealer;
    public Gtk.Button connect_button;
    public Gtk.Spinner spinner;

    public Gtk.ScrolledWindow scrolled { get; set; }
    public Gtk.Adjustment vadjustment;

    public signal void edit_dialog (Gee.HashMap data);
    public signal void duplicate_connection (Gee.HashMap data);
    public signal void confirm_delete (
        Gtk.ListBoxRow item,
        Gee.HashMap data
    );
    public signal void connect_to (
        Gee.HashMap data,
        Gtk.Spinner spinner,
        Gtk.Button button
    );

    public LibraryItem (Gee.HashMap<string, string> data) {
        Object (
            data: data
        );

        get_style_context ().add_class ("library-box");

        var box = new Gtk.Grid ();
        box.get_style_context ().add_class ("library-inner-box");
        box.margin_top = box.margin_bottom = box.margin_start = box.margin_end = 3;

        var color_box = new Gtk.Grid ();
        color_box.get_style_context ().add_class ("library-colorbox");
        color_box.set_size_request (12, 12);
        color_box.margin_top = color_box.margin_bottom = color_box.margin_start = color_box.margin_end = 9;

        color = Gdk.RGBA ();
        color.parse (data["color"]);
        try {
            var style = new Gtk.CssProvider ();
            style.load_from_string (
                "* {background-color: %s;}".printf (color.to_string ())
            );
            color_box.get_style_context ().add_provider (
                style,
                Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
            );
        } catch (Error e) {
            debug (
                "Internal error loading session chooser style: %s",
                e.message
            );
        }

        title = new Gtk.Label (data["title"]);
        title.get_style_context ().add_class ("text-bold");
        title.halign = Gtk.Align.START;
        title.ellipsize = Pango.EllipsizeMode.END;
        title.margin_end = 9;
        title.wrap = true;
        title.hexpand = true;

        box.attach (color_box, 0, 0, 1, 1);
        box.attach (title, 1, 0, 1, 1);

        connect_button = new Gtk.Button ();
        connect_button.label = _("Connect");
        connect_button.get_style_context ().add_class ("flat");

        var edit_button = new Gtk.Button ();
        edit_button.label = _("Edit Connection");
        edit_button.get_style_context ().add_class ("flat");

        var duplicate_button = new Gtk.Button ();
        duplicate_button.label = _("Duplicate Connection");
        duplicate_button.get_style_context ().add_class ("flat");

        var delete_button = new Gtk.Button ();
        delete_button.label = _("Delete Connection");
        delete_button.get_style_context ().add_class ("flat");

        var open_menu = new Gtk.MenuButton ();
        open_menu.set_icon_name ("view-more-symbolic");
        open_menu.get_style_context ().add_class ("library-btn");
        open_menu.tooltip_text = _("Options");

        var menu_separator = new Gtk.Separator (Gtk.Orientation.HORIZONTAL);
        menu_separator.margin_top = 6;
        menu_separator.margin_bottom = 6;

        var menu_grid = new Gtk.Grid ();
        menu_grid.hexpand = true;
        menu_grid.vexpand = true;
        menu_grid.margin_top = 3;
        menu_grid.margin_bottom = 3;
        menu_grid.orientation = Gtk.Orientation.VERTICAL;

        menu_grid.attach (connect_button, 0, 1, 1, 1);
        menu_grid.attach (edit_button, 0, 2, 1, 1);
        menu_grid.attach (duplicate_button, 0, 3, 1, 1);
        menu_grid.attach (menu_separator, 0, 4, 1, 1);
        menu_grid.attach (delete_button, 0, 5, 1, 1);

        var menu_popover = new Gtk.Popover ();
        menu_popover.set_child (menu_grid);

        open_menu.popover = menu_popover;
        open_menu.valign = Gtk.Align.CENTER;

        spinner = new Gtk.Spinner ();

        box.attach (spinner, 2, 0, 1, 1);
        box.attach (open_menu, 3, 0, 1, 1);

        var motion_grid = new Gtk.Grid ();
        motion_grid.margin_top = motion_grid.margin_bottom = motion_grid.margin_start = motion_grid.margin_end = 6;
        motion_grid.get_style_context ().add_class ("grid-motion");
        motion_grid.height_request = 18;

        motion_revealer = new Gtk.Revealer ();
        motion_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        motion_revealer.set_child (motion_grid);

        box.attach (motion_revealer, 0, 1, 4, 1);

        main_revealer = new Gtk.Revealer ();
        main_revealer.reveal_child = true;
        main_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        main_revealer.set_child (box);

        set_child (main_revealer);

        delete_button.clicked.connect (() => {
            confirm_delete (this, data);
        });

        edit_button.clicked.connect (() => {
            edit_dialog (data);
        });

        duplicate_button.clicked.connect (() => {
            duplicate_connection (data);
        });

        connect_button.clicked.connect (() => {
            spinner.start ();
            connect_button.sensitive = false;
            connect_to (data, spinner, connect_button);
        });

        // Event handling for prelight style classes can be controlled via standard CSS :hover selectors in GTK4.
    }
}
