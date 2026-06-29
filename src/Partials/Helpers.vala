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
    public class TitleBar : Gtk.Grid {
        public TitleBar (string text) {
            get_style_context ().add_class ("library-titlebar");

            var title = new Gtk.Label (text);
            title.get_style_context ().add_class ("h4");
            title.halign = Gtk.Align.CENTER;
            title.margin_top = 4;
            title.margin_bottom = 4;
            title.margin_start = 4;
            title.margin_end = 4;
            title.hexpand = true;

            this.attach (title, 0, 0, 1, 1);
        }
    }

    public class ResponseMessage : Gtk.Box {
        private Gtk.Label _label_widget;
        public string? label {
            get { return _label_widget.label; }
            set { _label_widget.label = value; }
        }
        public ResponseMessage () {
            Object (orientation: Gtk.Orientation.HORIZONTAL);
            _label_widget = new Gtk.Label ("");
            _label_widget.get_style_context ().add_class ("h4");
            _label_widget.halign = Gtk.Align.CENTER;
            _label_widget.valign = Gtk.Align.CENTER;
            _label_widget.justify = Gtk.Justification.CENTER;
            _label_widget.wrap = true;
            _label_widget.margin_bottom = 10;
            _label_widget.hexpand = true;
            append (_label_widget);
        }
    }

    public class Entry : Gtk.Entry {
        public Entry (string? placeholder, string? val) {
            hexpand = true;

            if (placeholder != null) {
                placeholder_text = placeholder;
            }

            if (val != null) {
                text = val;
            }
        }
    }

    public class ButtonClass : Gtk.Button {
        public ButtonClass (string text, string* class) {
            label = text;

            if (class != null) {
                var style_context = this.get_style_context ();
                style_context.add_class (class);
            }
        }
    }

    public class TableRow : Gtk.Grid {
        public TableRow (string text, int type) {
            if (type % 2 == 0) {
                get_style_context ().add_class ("row-odd");
            } else {
                get_style_context ().add_class ("row-even");
            }

            var title = new Gtk.Label (text);
            title.get_style_context ().add_class ("h4");
            title.halign = Gtk.Align.START;
            title.margin_start = 6;
            title.margin_end = 6;
            title.hexpand = true;

            this.attach (title, 0, 0, 1, 1);
        }
    }

    public class LabelForm : Gtk.Box {
        private Gtk.Label _label_widget;
        public string? label {
            get { return _label_widget.label; }
            set { _label_widget.label = value; }
        }
        public LabelForm (string text) {
            Object (orientation: Gtk.Orientation.HORIZONTAL);
            _label_widget = new Gtk.Label (text);
            halign = Gtk.Align.END;
            append (_label_widget);
        }
    }

    class UrlButton : Gtk.Button {
        public UrlButton (string label, string uri, string icon_name) {
            get_style_context ().add_class ("accent");
            get_style_context ().add_class ("flat");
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
            get_style_context ().add_class ("suggested-action");
            get_style_context ().add_class ("notebook-temp-fix");
            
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

    public class ParamEntry : Gtk.Entry {
        public ParamEntry (Widgets.QueryParamsDialog dialog, Gtk.InputPurpose? purpose = null) {
            hexpand = true;

            if (purpose != null) {
                set_input_purpose (purpose);
            }

            activate.connect (() => {
                dialog.run_query ();
            });
        }
    }
}
