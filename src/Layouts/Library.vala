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

public class Query.Layouts.Library : Gtk.Grid {
    public weak Query.Window window { get; construct; }

    public Gtk.Grid title;
    public Gtk.ListBox item_box;
    public Gtk.ScrolledWindow scroll;
    public Gtk.Revealer motion_revealer;
    private Gtk.Button delete_all;

    public Library (Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.VERTICAL,
            window: main_window,
            column_homogeneous: true
        );
    }

    construct {
        var motion_grid = new Gtk.Grid ();
        motion_grid.margin_top = motion_grid.margin_bottom = motion_grid.margin_start = motion_grid.margin_end = 6;
        motion_grid.get_style_context ().add_class ("grid-motion");
        motion_grid.height_request = 18;

        motion_revealer = new Gtk.Revealer ();
        motion_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        motion_revealer.set_child (motion_grid);

        var titlebar = new Query.Partials.TitleBar (_("SAVED CONNECTIONS"));

        title = new Gtk.Grid ();
        title.attach (titlebar, 0, 0);
        title.attach (motion_revealer, 0, 1);

        var toolbar = new Gtk.Grid ();
        toolbar.get_style_context ().add_class ("library-toolbar");

        delete_all = new Query.Partials.HeaderBarButton ("user-trash-symbolic", _("Delete All"));
        delete_all.halign = Gtk.Align.END;
        delete_all.hexpand = true;
        delete_all.clicked.connect (() => {
            confirm_delete_all ();
        });

        var reload_btn = new Query.Partials.HeaderBarButton ("view-refresh-symbolic", _("Reload Library"));
        reload_btn.clicked.connect (() => reload_library.begin ());

        var export_btn = new Query.Partials.HeaderBarButton ("document-save-symbolic", _("Export Library"));
        export_btn.clicked.connect (export_library);

        toolbar.attach (reload_btn, 0, 0, 1, 1);
        toolbar.attach (new Gtk.Separator (Gtk.Orientation.VERTICAL), 1, 0, 1, 1);
        toolbar.attach (export_btn, 2, 0, 1, 1);
        toolbar.attach (new Gtk.Separator (Gtk.Orientation.VERTICAL), 3, 0, 1, 1);
        toolbar.attach (delete_all, 4, 0, 1, 1);

        scroll = new Gtk.ScrolledWindow ();
        scroll.hscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
        scroll.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;

        item_box = new Gtk.ListBox ();
        item_box.add_css_class ("library-box");
        item_box.add_css_class ("sidebar");
        item_box.set_activate_on_single_click (false);
        item_box.selection_mode = Gtk.SelectionMode.SINGLE;
        item_box.valign = Gtk.Align.FILL;
        item_box.hexpand = true;
        item_box.vexpand = true;

        scroll.set_child (item_box);

        foreach (var conn in settings.saved_connections) {
            add_item (settings.arraify_data (conn));
        }

        if (settings.saved_connections.length > 0) {
            delete_all.sensitive = true;
        } else {
            delete_all.sensitive = false;
        }

        item_box.row_activated.connect ((box, row) => {
            var item = row as Query.Partials.LibraryItem;
            if (item == null) return;
            var data = item.data;
            var spinner = item.spinner;
            var connect_button = item.connect_button;
            init_connection_begin (data, spinner, connect_button);
        });

        attach (title, 0, 0, 1, 1);
        scroll.hexpand = true;
        scroll.vexpand = true;
        attach (scroll, 0, 1, 1, 2);
        attach (toolbar, 0, 3, 1, 1);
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
                window.connection_dialog.present ();

                window.connection_dialog.close_request.connect (() => {
                    window.connection_dialog = null;
                    return false;
                });
            }
        });

        item.duplicate_connection.connect ((data) => {
            duplicate_connection.begin (data);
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

        if (settings.saved_connections.length > 0) {
            delete_all.sensitive = true;
        } else {
            delete_all.sensitive = false;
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

    private void export_library () {
        var save_dialog = new Gtk.FileChooserNative (_("Pick a file"),
                                                     window,
                                                     Gtk.FileChooserAction.SAVE,
                                                     _("_Save"),
                                                     _("_Cancel"));

        save_dialog.modal = true;
        save_dialog.response.connect ((response_id) => {
            switch (response_id) {
                case Gtk.ResponseType.ACCEPT:
                    save_to_file (save_dialog.get_file ());
                    break;
            }
            save_dialog.destroy ();
        });

        save_dialog.show ();
    }

    private void save_to_file (File file) {
        var text = "";
        foreach (var conn in settings.saved_connections) {
            text += conn + "---\n";
        }

        try {
            file.replace_contents (text.data, null, false, GLib.FileCreateFlags.NONE, null, null);
        }
        catch (GLib.Error err) {
            export_warning (err.message);
        }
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

    private void export_warning (string message) {
        var dialog = new Adw.MessageDialog (window, _("Unable to Export Library"), message);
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
