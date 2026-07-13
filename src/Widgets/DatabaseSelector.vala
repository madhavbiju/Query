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
    private Gtk.DropDown drop_down;
    private Gtk.StringList string_model;

    private bool _updating = false;

    public string active_db { get; private set; default = ""; }

    public signal void database_selected (string db_name);

    public DatabaseSelector () {
        Object (orientation: Gtk.Orientation.HORIZONTAL, spacing: 0, halign: Gtk.Align.CENTER);

        string_model = new Gtk.StringList (null);

        drop_down = new Gtk.DropDown (string_model, null);
        drop_down.add_css_class ("flat");
        drop_down.valign = Gtk.Align.CENTER;
        drop_down.halign = Gtk.Align.CENTER;
        drop_down.show_arrow = true;
        drop_down.hexpand = false;

        append (drop_down);

        drop_down.notify["selected"].connect (() => {
            if (_updating) return;
            var idx = drop_down.selected;
            if (idx == Gtk.INVALID_LIST_POSITION) return;
            var item = string_model.get_string (idx);
            if (item != null && item != _("- Select Database -")) {
                active_db = item;
                database_selected (item);
            }
        });
    }

    public void update_active_db (string db_name) {
        _updating = true;
        active_db = db_name;
        uint n = string_model.get_n_items ();
        for (uint i = 0; i < n; i++) {
            if (string_model.get_string (i) == db_name) {
                drop_down.selected = i;
                _updating = false;
                return;
            }
        }
        _updating = false;
    }

    public void set_add_db_visible (bool visible) {
        // Add Database is now in the hamburger menu; no-op kept for API compatibility.
    }

    public void clear () {
        _updating = true;
        uint n = string_model.get_n_items ();
        if (n > 0) {
            string_model.splice (0, n, null);
        }
        active_db = "";
        _updating = false;
    }

    public void append_db (string db_name) {
        _updating = true;
        string_model.append (db_name);
        _updating = false;
    }

    public void select_db (string db_name) {
        update_active_db (db_name);
    }
}
