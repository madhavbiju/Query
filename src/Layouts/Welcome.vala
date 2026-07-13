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

public class Query.Layouts.Welcome : Gtk.Box {
    public unowned Query.Window window { get; construct; }

    public Welcome (Query.Window main_window) {
        Object (
            window: main_window
        );
    }

    construct {
        orientation = Gtk.Orientation.VERTICAL;

        var status_page = new Adw.StatusPage ();
        status_page.title = _("Welcome to Query");
        status_page.description = _("Connect to any local or remote database.");
        status_page.icon_name = "network-server-symbolic";

        var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 12);
        box.halign = Gtk.Align.CENTER;
        box.valign = Gtk.Align.START;
        box.width_request = 400;

        var list_box = new Gtk.ListBox ();
        list_box.selection_mode = Gtk.SelectionMode.NONE;
        list_box.add_css_class ("boxed-list");

        var row0 = new Adw.ActionRow ();
        row0.title = _("Add a New Database");
        row0.subtitle = _("Connect to a database and save it in your library");
        row0.add_prefix (new Gtk.Image.from_icon_name ("bookmark-new-symbolic"));
        row0.activatable = true;

        var row1 = new Adw.ActionRow ();
        row1.title = _("New Window");
        row1.subtitle = _("Open a new query window");
        row1.add_prefix (new Gtk.Image.from_icon_name ("window-new-symbolic"));
        row1.activatable = true;

        var row2 = new Adw.ActionRow ();
        row2.title = _("Import Connections");
        row2.subtitle = _("Import previously exported query connections");
        row2.add_prefix (new Gtk.Image.from_icon_name ("folder-download-symbolic"));
        row2.activatable = true;

        list_box.append (row0);
        list_box.append (row1);
        list_box.append (row2);

        list_box.row_activated.connect ((row) => {
            if (row == row0) {
                Query.Services.ActionManager.action_from_group (Query.Services.ActionManager.ACTION_NEW_CONNECTION, window.action_manager.actions);
            } else if (row == row1) {
                Query.Services.ActionManager.action_from_group (Query.Services.ActionManager.ACTION_NEW_WINDOW, window.action_manager.actions);
            } else if (row == row2) {
                import_file ();
            }
        });

        box.append (list_box);
        status_page.set_child (box);
        append (status_page);
    }

    private void import_file () {
        var open_dialog = new Gtk.FileChooserNative (_("Select a file"),
                                                     window,
                                                     Gtk.FileChooserAction.OPEN,
                                                     _("_Open"),
                                                     _("_Cancel"));

        open_dialog.modal = true;
        open_dialog.response.connect (open_file);
        open_dialog.show ();
    }

    private void open_file (Gtk.NativeDialog dialog, int response_id) {
        var open_dialog = dialog as Gtk.FileChooserNative;

        switch (response_id) {
            case Gtk.ResponseType.ACCEPT:
                var file = open_dialog.get_file ();
                uint8[] file_contents;

                try {
                    file.load_contents (null, out file_contents, null);
                }
                catch (GLib.Error err) {
                    import_warning (err.message);
                }
                var imported_connections = (string) file_contents;
                var data = imported_connections.split ("---\n");
                foreach (var import in data) {
                    if (import == "") {
                        continue;
                    }
                    var array = settings.arraify_data (import);
                    array["id"] = settings.tot_connections.to_string ();
                    settings.add_connection (array);
                }

                window.main.library.reload_library.begin ();

            break;

            case Gtk.ResponseType.CANCEL:
            break;
        }

        open_dialog.destroy ();
    }

    private void import_warning (string message) {
        var dialog = new Adw.MessageDialog (window, _("Unable to Import Library"), message);
        dialog.add_response ("close", _("Close"));
        dialog.default_response = "close";
        dialog.response.connect ((response) => {
            dialog.destroy ();
        });
        dialog.present ();
    }
}
