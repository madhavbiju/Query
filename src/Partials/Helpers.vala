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
    public class ResponseMessage : Gtk.Box {
        private Gtk.Label _label_widget;
        public string? label {
            get { return _label_widget.label; }
            set { _label_widget.label = value; }
        }
        public ResponseMessage () {
            Object (orientation: Gtk.Orientation.HORIZONTAL);
            _label_widget = new Gtk.Label ("");
            _label_widget.add_css_class ("heading");
            _label_widget.halign = Gtk.Align.CENTER;
            _label_widget.valign = Gtk.Align.CENTER;
            _label_widget.justify = Gtk.Justification.CENTER;
            _label_widget.wrap = true;
            _label_widget.margin_bottom = 10;
            _label_widget.hexpand = true;
            append (_label_widget);
        }
    }

    public class ButtonClass : Gtk.Button {
        public ButtonClass (string text, string* class) {
            label = text;

            if (class != null) {
                add_css_class (class);
            }
        }
    }

    class UrlButton : Gtk.Button {
        public UrlButton (string label, string uri, string icon_name) {
            add_css_class ("accent");
            add_css_class ("flat");
            tooltip_text = uri;

            var icon = new Gtk.Image.from_icon_name (icon_name);
            icon.valign = Gtk.Align.CENTER;

            var title = new Gtk.Label (label);
            title.ellipsize = Pango.EllipsizeMode.END;

            var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
            box.append (icon);
            box.append (title);

            set_child (box);

            clicked.connect (() => {
                try {
                    AppInfo.launch_default_for_uri (uri, null);
                } catch (Error e) {
                    warning ("%s\n", e.message);
                }
            });
        }
    }

    public class RunQueryButton : Gtk.Button {
        public RunQueryButton () {
            add_css_class ("suggested-action");
            add_css_class ("notebook-temp-fix");

            var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
            var image = new Gtk.Image.from_icon_name ("media-playback-start-symbolic");
            image.valign = Gtk.Align.CENTER;
            var label = new Gtk.Label (_("Run Query"));
            box.append (image);
            box.append (label);
            set_child (box);

            tooltip_markup = "%s (<b>Ctrl+Enter</b>)".printf (_("Run Query"));
        }
    }
}
