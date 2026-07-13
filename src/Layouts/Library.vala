/*
* Copyright (c) 2011-2019 Alecaddd (http://alecaddd.com)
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

public class Query.Layouts.Library : Gtk.Box {
    public weak Query.Window window { get; construct; }

    public Gtk.Box title;
    public Gtk.ListBox item_box;
    public Gtk.ScrolledWindow scroll;
    public Gtk.Revealer motion_revealer;

    public Library (Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.VERTICAL,
            spacing: 0,
            window: main_window
        );
    }

    construct {
        var motion_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        motion_box.margin_top = motion_box.margin_bottom = motion_box.margin_start = motion_box.margin_end = 6;
        motion_box.add_css_class ("grid-motion");
        motion_box.height_request = 18;

        motion_revealer = new Gtk.Revealer ();
        motion_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        motion_revealer.set_child (motion_box);

        var heading_label = new Gtk.Label (_("SAVED CONNECTIONS"));
        heading_label.add_css_class ("heading");
        heading_label.add_css_class ("dim-label");
        heading_label.halign = Gtk.Align.START;
        heading_label.margin_top = 18;
        heading_label.margin_bottom = 6;
        heading_label.margin_start = heading_label.margin_end = 12;

        title = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        title.append (heading_label);
        title.append (motion_revealer);

        scroll = new Gtk.ScrolledWindow ();
        scroll.hscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
        scroll.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;

        item_box = new Gtk.ListBox ();
        item_box.add_css_class ("navigation-sidebar");
        item_box.add_css_class ("library-box");
        item_box.add_css_class ("sidebar");
        item_box.set_activate_on_single_click (true);
        item_box.selection_mode = Gtk.SelectionMode.NONE;
        item_box.valign = Gtk.Align.FILL;
        item_box.hexpand = true;
        item_box.vexpand = true;

        scroll.set_child (item_box);

        foreach (var conn in settings.saved_connections) {
            add_item (settings.arraify_data (conn));
        }

        item_box.row_activated.connect ((box, row) => {
            var item = row as Query.Partials.LibraryItem;
            if (item == null) return;
            var data = item.data;
            var spinner = item.spinner;
            var connect_button = item.connect_button;
            init_connection_begin (data, spinner, connect_button);
        });

        append (title);
        scroll.hexpand = true;
        scroll.vexpand = true;
        append (scroll);
    }

    public void confirm_delete (Gtk.ListBoxRow item, Gee.HashMap<string, string> data) {
        var dialog = new Adw.MessageDialog (window, _("Are you sure you want to proceed?"), _("By deleting this connection you won’t be able to recover this data."));
        dialog.add_response ("cancel", _("Cancel"));
        dialog.add_response ("delete", _("Yes, Delete!"));
        dialog.set_response_appearance ("delete", Adw.ResponseAppearance.DESTRUCTIVE);
        dialog.default_response = "cancel";

        dialog.response.connect ((response) => {
            if (response == "delete") {
                settings.delete_connection (data);
                item_box.remove (item);
                reload_library.begin ();
            }
            dialog.destroy ();
        });
        dialog.present ();
    }

    public void confirm_delete_all () {
        var dialog = new Adw.MessageDialog (window, _("Are you sure you want to proceed?"), _("All the data will be deleted and you won’t be able to recover it."));
        dialog.add_response ("cancel", _("Cancel"));
        dialog.add_response ("delete", _("Yes, Delete All!"));
        dialog.set_response_appearance ("delete", Adw.ResponseAppearance.DESTRUCTIVE);
        dialog.default_response = "cancel";

        dialog.response.connect ((response) => {
            if (response == "delete") {
                settings.clear_connections ();
                reload_library.begin ();
            }
            dialog.destroy ();
        });
        dialog.present ();
    }

    public void add_item (Gee.HashMap<string, string> data) {
        var item = new Query.Partials.LibraryItem (data);
        item.scrolled = scroll;
        item_box.append (item);

        item.confirm_delete.connect ((item, data) => {
            confirm_delete (item, data);
        });

        item.edit_dialog.connect ((data) => {
            window.data_manager.data = data;

            if (window.connection_dialog == null) {
                window.connection_dialog = new Query.Widgets.ConnectionDialog (window);
                window.connection_dialog.present (window);

                window.connection_dialog.closed.connect (() => {
                    window.connection_dialog = null;
                });
            }
        });

        item.duplicate_connection.connect ((data) => {
            duplicate_connection.begin (data);
        });

        item.connect_to.connect ((data, spinner, btn) => {
            init_connection_begin (data, spinner, btn);
        });
    }

    public async void reload_library () {
        // Clear all list rows
        Gtk.Widget? child = item_box.get_first_child ();
        while (child != null) {
            Gtk.Widget? next = child.get_next_sibling ();
            item_box.remove (child);
            child = next;
        }

        foreach (var conn in settings.saved_connections) {
            add_item (settings.arraify_data (conn));
        }
    }

    public async void check_add_item (Gee.HashMap<string, string> data) {
        foreach (var conn in settings.saved_connections) {
            var check = settings.arraify_data (conn);
            if (check["id"] == data["id"]) {
                settings.edit_connection (data, conn);
                yield reload_library ();
                return;
            }
        }
        settings.add_connection (data);
        yield reload_library ();
    }

    public void init_connection_begin (Gee.HashMap<string, string> data, Gtk.Spinner spinner, Gtk.Button connect_button) {
        init_connection.begin (data, spinner, connect_button);
    }

    public async void init_connection (Gee.HashMap<string, string> data, Gtk.Spinner spinner, Gtk.Button connect_button) {
        yield toggle_connection_spinner (true, spinner, connect_button);

        if (data["has_ssh"] == "true") {
            try {
                yield open_ssh_connection (data, spinner, connect_button);
            } catch (ThreadError e) {
                yield toggle_connection_spinner (false, spinner, connect_button);
                connection_warning (e.message, data["title"]);
            }
        } else {
            yield open_connection (data, spinner, connect_button);
        }
    }

    public async void open_ssh_connection (Gee.HashMap<string, string> data, Gtk.Spinner spinner, Gtk.Button connect_button) throws ThreadError {
        var connection_manager = new Query.Services.ConnectionManager (window, data);

        connection_manager.ssh_tunnel_ready.connect (() => {
            open_connection.begin (data, spinner, connect_button, connection_manager);
        });

        SourceFunc callback = open_ssh_connection.callback;
        new Thread <void*> (null, () => {
            try {
                connection_manager.ssh_tunnel_init (true);
            } catch (Error e) {
                var error_msg = e.message;
                Idle.add (() => {
                    toggle_connection_spinner.begin (false, spinner, connect_button);
                    connection_warning (error_msg, data["title"]);
                    return false;
                });
            }

            Idle.add ((owned) callback);
            Thread.exit (null);

            return null;
        });

        yield;
    }

    public async void open_connection (Gee.HashMap<string, string> data, Gtk.Spinner spinner, Gtk.Button connect_button, Query.Services.ConnectionManager? cnn_manager = null) {
        var result = new Gee.HashMap<string, string> ();
        var connection_manager = cnn_manager != null ? cnn_manager : new Query.Services.ConnectionManager (window, data);

        try {
            result = yield connection_manager.init_connection ();
        } catch (ThreadError e) {
            yield toggle_connection_spinner (false, spinner, connect_button);
            connection_warning (e.message, data["title"]);
            return;
        }

        if (result["status"] != "true") {
            yield toggle_connection_spinner (false, spinner, connect_button);
            connection_warning (result["msg"], data["title"]);
            return;
        }

        window.data_manager.data = data;
        yield window.main.connection_opened (connection_manager);

        yield toggle_connection_spinner (false, spinner, connect_button);
    }

    public void check_open_sqlite_file (string uri, string title) {
        var item_found = false;
        Gee.HashMap<string, string> connection_data = null;

        foreach (var conn in settings.saved_connections) {
            var data = settings.arraify_data (conn);
            if (data["file_path"] != null && data["file_path"] == uri) {
                item_found = true;
                connection_data = data;
                break;
            }
        }

        if (item_found) {
            init_connection_begin (connection_data, null, null);
        } else {
            var data = new Gee.HashMap<string, string> ();
            data.set ("id", settings.tot_connections.to_string ());
            data.set ("title", title);
            data.set ("color", "rgba(222,222,222,1)");
            data.set ("type", "SQLite");
            data.set ("host", "");
            data.set ("name", "");
            data.set ("file_path", uri);
            data.set ("username", "");
            data.set ("password", "");
            data.set ("port", "");
            data.set ("has_ssh", "false");
            data.set ("ssh_host", "");
            data.set ("ssh_username", "");
            data.set ("ssh_password", "");
            data.set ("ssh_port", "");
            data.set ("ssh_identity_file", "");
            data.set ("ssh_pubkey_file", "");
            data.set ("use_ssl", "false");

            init_connection_begin (data, null, null);
        }
    }

    public async void toggle_connection_spinner (bool type, Gtk.Spinner? spinner, Gtk.Button? connect_button) {
        if (spinner == null || connect_button == null) {
            return;
        }

        connect_button.sensitive = !type;

        if (type == true) {
            spinner.start ();
            return;
        }

        spinner.stop ();
    }

    private void connection_warning (string message, string title) {
        var dialog = new Adw.MessageDialog (window, _("Unable to Connect to %s").printf (title), message);
        dialog.add_response ("close", _("Close"));
        dialog.default_response = "close";
        dialog.response.connect ((response) => {
            dialog.destroy ();
        });
        dialog.present ();
    }

    private async void duplicate_connection (Gee.HashMap<string, string> data) {
        if (data["type"] != "SQLite") {
            try {
                data["password"] = yield password_mngr.get_password_async (data["id"]);
            } catch (Error e) {
                debug ("Unable to get the password from libsecret");
            }
        }

        data["id"] = settings.tot_connections.to_string ();
        data["title"] = data["title"] + _(" (Copy)");

        settings.add_connection (data);

        yield reload_library ();
    }
}
