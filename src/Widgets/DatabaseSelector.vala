/*
 * Copyright (c) 2026 Query Developers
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
 */

using Gtk;
using Adw;

public class Query.Widgets.DatabaseSelector : Gtk.Box {
    private Gtk.MenuButton menu_button;
    private Gtk.Label active_db_label;
    private Gtk.Popover popover;
    private Gtk.Box db_list_box;
    private Gtk.Button add_db_button;

    public string active_db { get; private set; default = ""; }

    public signal void database_selected (string db_name);
    public signal void add_database ();

    public DatabaseSelector () {
        Object (orientation: Gtk.Orientation.HORIZONTAL, spacing: 0);

        menu_button = new Gtk.MenuButton ();
        menu_button.add_css_class ("flat");
        append (menu_button);

        var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        active_db_label = new Gtk.Label (_("Select Database"));
        active_db_label.ellipsize = Pango.EllipsizeMode.END;
        active_db_label.max_width_chars = 25;
        
        var arrow = new Gtk.Image.from_icon_name ("pan-down-symbolic");
        box.append (active_db_label);
        box.append (arrow);
        menu_button.set_child (box);

        popover = new Gtk.Popover ();
        var popover_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 2);
        popover_box.margin_top = popover_box.margin_bottom = popover_box.margin_start = popover_box.margin_end = 6;

        var add_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        var add_icon = new Gtk.Image.from_icon_name ("list-add-symbolic");
        var add_label = new Gtk.Label (_("Add Database"));
        add_box.append (add_icon);
        add_box.append (add_label);

        add_db_button = new Gtk.Button ();
        add_db_button.add_css_class ("flat");
        add_db_button.set_child (add_box);
        add_db_button.clicked.connect (() => {
            add_database ();
            popover.popdown ();
        });

        var sep = new Gtk.Separator (Gtk.Orientation.HORIZONTAL);
        sep.margin_top = sep.margin_bottom = 2;

        db_list_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 2);

        popover_box.append (add_db_button);
        popover_box.append (sep);
        
        var scroll = new Gtk.ScrolledWindow ();
        scroll.hscrollbar_policy = Gtk.PolicyType.NEVER;
        scroll.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
        scroll.max_content_height = 250;
        scroll.propagate_natural_height = true;
        scroll.set_child (db_list_box);
        popover_box.append (scroll);

        popover.set_child (popover_box);
        menu_button.set_popover (popover);
    }

    public void update_active_db (string db_name) {
        active_db_label.label = db_name;
        active_db = db_name;
    }

    public void set_add_db_visible (bool visible) {
        add_db_button.visible = visible;
    }

    public void clear () {
        Gtk.Widget? child = db_list_box.get_first_child ();
        while (child != null) {
            db_list_box.remove (child);
            child = db_list_box.get_first_child ();
        }
    }

    public void append_db (string db_name) {
        var button = new Gtk.Button.with_label (db_name);
        button.add_css_class ("flat");
        button.halign = Gtk.Align.FILL;
        var label = button.get_child () as Gtk.Label;
        if (label != null) {
            label.xalign = 0;
        }
        button.clicked.connect (() => {
            update_active_db (db_name);
            database_selected (db_name);
            popover.popdown ();
        });
        db_list_box.append (button);
    }

    public void select_db (string db_name) {
        update_active_db (db_name);
    }
}
