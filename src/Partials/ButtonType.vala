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

namespace Query.Partials {
    public class HeaderBarButton : Gtk.Button {
        public HeaderBarButton (string icon_name, string tooltip) {
            can_focus = false;

            Gtk.Image image;

            if (icon_name.contains ("/")) {
                image = new Gtk.Image.from_resource (icon_name);
            } else {
                image = new Gtk.Image.from_icon_name (icon_name);
            }

            image.margin_top = 3;
            image.margin_bottom = 3;
            image.margin_start = 3;
            image.margin_end = 3;

            add_css_class ("flat");
            set_tooltip_text (tooltip);
            set_child (image);
        }
    }

    public class ToolBarButton : Gtk.Box {
        public ToolBarButton (string icon_name, string tooltip, string label) {
            Object (orientation: Gtk.Orientation.HORIZONTAL, spacing: 6);
            name = tooltip;
            halign = Gtk.Align.CENTER;

            Gtk.Image icon;
            var title = new Gtk.Label (label);

            if (icon_name.contains ("/")) {
                icon = new Gtk.Image.from_resource (icon_name);
            } else {
                icon = new Gtk.Image.from_icon_name (icon_name);
            }

            icon.margin_top = 2;
            icon.margin_bottom = 2;
            icon.margin_start = 2;
            icon.margin_end = 2;

            append (icon);
            append (title);
        }
    }
}
