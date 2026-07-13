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

        var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        box.margin_top = box.margin_bottom = 2;
        box.margin_start = 0;
        box.margin_end = 0;

        var color_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        string colorbox_cls = "library-colorbox-%u".printf (Random.next_int ());
        color_box.add_css_class ("library-colorbox");
        color_box.add_css_class (colorbox_cls);
        color_box.set_size_request (12, 12);
        color_box.margin_start = 0;
        color_box.margin_end = 8;
        color_box.margin_top = color_box.margin_bottom = 9;

        color = Gdk.RGBA ();
        color.parse (data["color"]);
        try {
            var style = new Gtk.CssProvider ();
            style.load_from_string (
                ".%s { background-color: %s; }".printf (colorbox_cls, color.to_string ())
            );
            Gtk.StyleContext.add_provider_for_display (
                Gdk.Display.get_default (),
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
        title.add_css_class ("text-bold");
        title.halign = Gtk.Align.START;
        title.ellipsize = Pango.EllipsizeMode.END;
        title.margin_end = 9;
        title.wrap = true;
        title.hexpand = true;

        var header_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        header_box.append (color_box);
        header_box.append (title);

        connect_button = new Gtk.Button ();
        connect_button.label = _("Connect");
        connect_button.add_css_class ("flat");

        var edit_button = new Gtk.Button ();
        edit_button.label = _("Edit Connection");
        edit_button.add_css_class ("flat");

        var duplicate_button = new Gtk.Button ();
        duplicate_button.label = _("Duplicate Connection");
        duplicate_button.add_css_class ("flat");

        var delete_button = new Gtk.Button ();
        delete_button.label = _("Delete Connection");
        delete_button.add_css_class ("flat");

        var open_menu = new Gtk.MenuButton ();
        open_menu.set_icon_name ("view-more-symbolic");
        open_menu.add_css_class ("flat");
        open_menu.tooltip_text = _("Options");

        var menu_separator = new Gtk.Separator (Gtk.Orientation.HORIZONTAL);
        menu_separator.margin_top = 6;
        menu_separator.margin_bottom = 6;

        var menu_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 3);
        menu_box.hexpand = true;
        menu_box.vexpand = true;
        menu_box.margin_top = 3;
        menu_box.margin_bottom = 3;

        menu_box.append (connect_button);
        menu_box.append (edit_button);
        menu_box.append (duplicate_button);
        menu_box.append (menu_separator);
        menu_box.append (delete_button);

        var menu_popover = new Gtk.Popover ();
        menu_popover.set_child (menu_box);

        open_menu.popover = menu_popover;
        open_menu.valign = Gtk.Align.CENTER;
        open_menu.halign = Gtk.Align.END;

        spinner = new Gtk.Spinner ();

        header_box.append (spinner);
        header_box.append (open_menu);

        var motion_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        motion_box.margin_top = motion_box.margin_bottom = motion_box.margin_start = motion_box.margin_end = 6;
        motion_box.add_css_class ("grid-motion");
        motion_box.height_request = 18;

        motion_revealer = new Gtk.Revealer ();
        motion_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        motion_revealer.set_child (motion_box);

        box.append (header_box);
        box.append (motion_revealer);

        main_revealer = new Gtk.Revealer ();
        main_revealer.reveal_child = true;
        main_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        main_revealer.set_child (box);

        set_child (main_revealer);

        delete_button.clicked.connect (() => {
            menu_popover.popdown ();
            confirm_delete (this, data);
        });

        edit_button.clicked.connect (() => {
            menu_popover.popdown ();
            edit_dialog (data);
        });

        duplicate_button.clicked.connect (() => {
            menu_popover.popdown ();
            duplicate_connection (data);
        });

        connect_button.clicked.connect (() => {
            menu_popover.popdown ();
            spinner.start ();
            connect_button.sensitive = false;
            connect_to (data, spinner, connect_button);
        });

        // Event handling for prelight style classes can be controlled via standard CSS :hover selectors in GTK4.
    }
}
