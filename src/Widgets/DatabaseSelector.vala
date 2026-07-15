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

public class Query.Widgets.DatabaseSelector : Gtk.Box {
    private Gtk.MenuButton menu_button;
    private Gtk.Popover popover;
    private Gtk.ListBox list_box;

    private bool _updating = false;

    public string active_db { get; private set; default = ""; }

    public signal void database_selected (string db_name);

    public DatabaseSelector () {
        Object (orientation: Gtk.Orientation.HORIZONTAL, spacing: 0, halign: Gtk.Align.CENTER);

        popover = new Gtk.Popover ();
        popover.add_css_class ("menu");
        popover.set_size_request (180, -1);

        var scrolled = new Gtk.ScrolledWindow ();
        scrolled.max_content_height = 400;
        scrolled.propagate_natural_height = true;
        scrolled.set_policy (Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC);

        list_box = new Gtk.ListBox ();
        list_box.selection_mode = Gtk.SelectionMode.SINGLE;

        scrolled.child = list_box;
        popover.child = scrolled;

        menu_button = new Gtk.MenuButton ();
        menu_button.always_show_arrow = true;
        menu_button.add_css_class ("flat");
        menu_button.valign = Gtk.Align.CENTER;
        menu_button.halign = Gtk.Align.CENTER;
        menu_button.popover = popover;
        menu_button.hexpand = false;

        append (menu_button);

        list_box.row_activated.connect ((row) => {
            if (_updating) return;
            var label = row.child as Gtk.Label;
            if (label != null) {
                var item = label.label;
                if (item != null && item != _("- Select Database -")) {
                    active_db = item;
                    menu_button.label = active_db;
                    popover.popdown ();
                    database_selected (item);
                }
            }
        });
    }

    public void update_active_db (string db_name) {
        _updating = true;
        active_db = db_name;
        menu_button.label = db_name;
        Gtk.Widget? child = list_box.get_first_child ();
        while (child != null) {
            var row = child as Gtk.ListBoxRow;
            if (row != null) {
                var label = row.child as Gtk.Label;
                if (label != null && label.label == db_name) {
                    list_box.select_row (row);
                    _updating = false;
                    return;
                }
            }
            child = child.get_next_sibling ();
        }
        _updating = false;
    }

    public void set_add_db_visible (bool visible) {
        // Add Database is now in the hamburger menu; no-op kept for API compatibility.
    }

    public void clear () {
        _updating = true;
        Gtk.Widget? child = list_box.get_first_child ();
        while (child != null) {
            var next = child.get_next_sibling ();
            list_box.remove (child);
            child = next;
        }
        active_db = "";
        _updating = false;
    }

    public void append_db (string db_name) {
        _updating = true;
        var row = new Gtk.ListBoxRow ();
        var label = new Gtk.Label (db_name);
        label.halign = Gtk.Align.START;
        row.child = label;
        list_box.append (row);
        _updating = false;
    }

    public void select_db (string db_name) {
        update_active_db (db_name);
    }
}
