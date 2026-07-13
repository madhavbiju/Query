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

        color = Gdk.RGBA ();
        color.parse (data["color"]);

        var color_draw = new Gtk.DrawingArea ();
        color_draw.set_size_request (12, 12);
        color_draw.margin_start = 0;
        color_draw.margin_end = 8;
        color_draw.margin_top = color_draw.margin_bottom = 9;
        color_draw.valign = Gtk.Align.CENTER;
        var item_color = color;
        color_draw.set_draw_func ((area, cr, width, height) => {
            cr.arc (width / 2.0, height / 2.0, width / 2.0, 0, 2 * Math.PI);
            cr.set_source_rgba (item_color.red, item_color.green, item_color.blue, item_color.alpha);
            cr.fill_preserve ();
            cr.set_source_rgba (0, 0, 0, 0.2);
            cr.set_line_width (1);
            cr.stroke ();
        });

        title = new Gtk.Label (data["title"]);
        title.add_css_class ("text-bold");
        title.halign = Gtk.Align.START;
        title.ellipsize = Pango.EllipsizeMode.END;
        title.margin_end = 9;
        title.wrap = true;
        title.hexpand = true;

        var header_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        header_box.append (color_draw);
        header_box.append (title);

        connect_button = new Gtk.Button ();
        connect_button.label = _("Connect");
        connect_button.add_css_class ("flat");
        connect_button.valign = Gtk.Align.CENTER;

        spinner = new Gtk.Spinner ();

        var action_group = new GLib.SimpleActionGroup ();

        var edit_action = new GLib.SimpleAction ("edit", null);
        edit_action.activate.connect (() => { edit_dialog (data); });

        var duplicate_action = new GLib.SimpleAction ("duplicate", null);
        duplicate_action.activate.connect (() => { duplicate_connection (data); });

        var delete_action = new GLib.SimpleAction ("delete", null);
        delete_action.activate.connect (() => { confirm_delete (this, data); });

        action_group.add_action (edit_action);
        action_group.add_action (duplicate_action);
        action_group.add_action (delete_action);
        insert_action_group ("item", action_group);

        var options_menu = new GLib.Menu ();
        var actions_section = new GLib.Menu ();
        actions_section.append (_("Edit Connection"), "item.edit");
        actions_section.append (_("Duplicate Connection"), "item.duplicate");
        options_menu.append_section (null, actions_section);
        var delete_section = new GLib.Menu ();
        delete_section.append (_("Delete Connection"), "item.delete");
        options_menu.append_section (null, delete_section);

        var open_menu = new Gtk.MenuButton ();
        open_menu.set_icon_name ("view-more-symbolic");
        open_menu.add_css_class ("flat");
        open_menu.tooltip_text = _("Options");
        open_menu.menu_model = options_menu;
        open_menu.valign = Gtk.Align.CENTER;
        open_menu.halign = Gtk.Align.END;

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

        connect_button.clicked.connect (() => {
            spinner.start ();
            connect_button.sensitive = false;
            connect_to (data, spinner, connect_button);
        });
    }
}
