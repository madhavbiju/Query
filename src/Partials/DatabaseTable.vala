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

public class Query.Partials.DataBaseTable : Gtk.ListBoxRow {
    private string _name;
    private string _badge;
    private GLib.Icon _icon;

    private Gtk.Image icon_widget;
    private Gtk.Label label_widget;
    private Gtk.Label badge_widget;
    private Gtk.Box box;

    public string name {
        get { return _name; }
        set {
            _name = value;
            label_widget.label = value;
        }
    }

    public string badge {
        get { return _badge; }
        set {
            _badge = value;
            badge_widget.label = value;
            badge_widget.visible = (value != "" && value != "0");
        }
    }

    public GLib.Icon icon {
        get { return _icon; }
        set {
            _icon = value;
            icon_widget.gicon = value;
        }
    }

    public signal void edited (string new_name);

    public DataBaseTable (string table_name = "", Gtk.ListBox list) {
        _name = table_name;

        box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        box.margin_start = box.margin_end = 6;
        box.margin_top = box.margin_bottom = 6;

        icon_widget = new Gtk.Image ();
        label_widget = new Gtk.Label (_name);
        label_widget.hexpand = true;
        label_widget.halign = Gtk.Align.START;
        label_widget.ellipsize = Pango.EllipsizeMode.END;

        badge_widget = new Gtk.Label ("");
        badge_widget.get_style_context ().add_class ("table-count-badge");

        box.append (icon_widget);
        box.append (label_widget);
        box.append (badge_widget);

        set_child (box);
    }
}
