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

public class Query.Widgets.ConnectionDialog : Adw.Dialog {
    public weak Query.Window window { get; construct; }
    private Query.Services.ConnectionManager? connection_manager { get; set; default = null; }
    private Gtk.Box main_box;

    public Query.Partials.ButtonClass test_button;
    public Query.Partials.ButtonClass connect_button;
    public Query.Partials.ButtonClass cancel_button;
    public Query.Partials.ButtonClass save_button;

    private Gtk.Label header_title;
    private Gtk.ColorButton color_picker;
    private Gtk.InfoBar infobar;
    private Gtk.Label infobar_label;
    private string infobar_label_missing_private_key = _("Missing SSH Key file!");
    private string infobar_label_missing_public_key = _("Missing SSH public key!");

    private Query.Partials.LabelForm db_file_label;
    private Query.Partials.LabelForm db_host_label;
    private Query.Partials.LabelForm db_name_label;
    private Query.Partials.LabelForm db_username_label;
    private Query.Partials.LabelForm db_password_label;
    private Query.Partials.LabelForm db_port_label;

    private Gtk.Entry connection_id;
    private Query.Partials.Entry title_entry;
    private Gee.HashMap<int, string> db_types;
    private Gtk.ComboBox db_type_entry;
    private Query.Partials.Entry db_host_entry;
    private Query.Partials.Entry db_name_entry;
    private Query.Partials.Entry db_username_entry;
    private Query.Partials.Entry db_password_entry;
    private Query.Partials.Entry db_port_entry;
    private Gtk.Entry db_file_entry;
    private Gtk.Box db_file_container;

    private string keyfile1;
    private string keyfile2;
    private Query.Partials.LabelForm ssl_switch_label;
    private Gtk.Grid ssl_switch_container;
    private Gtk.Switch ssl_switch;
    private Query.Partials.LabelForm ssh_switch_label;
    private Gtk.Grid ssh_switch_container;
    private Gtk.Switch ssh_switch;
    private Query.Partials.LabelForm ssh_host_label;
    private Query.Partials.Entry ssh_host_entry;
    private Query.Partials.LabelForm ssh_username_label;
    private Query.Partials.Entry ssh_username_entry;
    private Query.Partials.LabelForm ssh_password_label;
    private Query.Partials.Entry ssh_password_entry;
    private Query.Partials.LabelForm ssh_port_label;
    private Query.Partials.Entry ssh_port_entry;
    private Query.Partials.LabelForm ssh_identity_file_label;
    private Gtk.Entry ssh_identity_file_entry;
    private Gtk.Box ssh_identity_file_container;
    private Query.Partials.LabelForm ssh_pubkey_file_label;
    private Gtk.Entry ssh_pubkey_file_entry;
    private Gtk.Box ssh_pubkey_file_container;

    private Gtk.Spinner spinner;
    private Query.Partials.ResponseMessage response_msg;

    enum Column {
        DBTYPE
    }

    enum Action {
        TEST,
        SAVE,
        CANCEL,
        CONNECT
    }

    public ConnectionDialog (Query.Window? parent) {
        Object (
            title: _("Connection"),
            window: parent,
            content_width: 540,
            content_height: 585
        );
    }

    construct {
        set_id ();
        build_content ();
        toggle_ssh_fields (false);
        build_actions ();
        populate_data.begin ();
        change_sensitivity ();
    }

    private void set_id () {
        var id = settings.tot_connections;

        connection_id = new Gtk.Entry ();
        connection_id.text = id.to_string ();
    }

    private void build_content () {
        main_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);

        var scroll = new Gtk.ScrolledWindow ();
        scroll.hscrollbar_policy = Gtk.PolicyType.NEVER;
        scroll.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
        scroll.vexpand = true;
        scroll.hexpand = true;
        main_box.append (scroll);

        var body = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        body.margin_start = body.margin_end = body.margin_top = body.margin_bottom = 12;
        scroll.set_child (body);

        db_types = new Gee.HashMap<int, string> ();
        db_types.set (0, "MySQL");
        db_types.set (1, "MariaDB");
        db_types.set (2, "PostgreSQL");
        db_types.set (3, "SQLite");

        var header_grid = new Gtk.Grid ();
        header_grid.margin_start = 30;
        header_grid.margin_end = 30;
        header_grid.margin_bottom = 10;

        var image = new Gtk.Image.from_icon_name ("network-server-symbolic");
        image.set_pixel_size (48);
        image.margin_end = 10;

        header_title = new Gtk.Label (_("New Connection"));
        header_title.get_style_context ().add_class ("title-2");
        header_title.halign = Gtk.Align.START;
        header_title.ellipsize = Pango.EllipsizeMode.END;
        header_title.margin_end = 10;
        header_title.wrap = true;
        header_title.hexpand = true;

        color_picker = new Gtk.ColorButton ();
        var init_color = Gdk.RGBA ();
        init_color.parse ("#dedede");
        color_picker.rgba = init_color;
        color_picker.get_style_context ().add_class ("color-picker");
        color_picker.can_focus = false;
        color_picker.set_tooltip_text (_("Select connection color"));

        header_grid.attach (image, 0, 0, 1, 2);
        header_grid.attach (header_title, 1, 0, 1, 2);
        header_grid.attach (color_picker, 2, 0, 1, 1);

        body.append (header_grid);

        var form_grid = new Gtk.Grid ();
        form_grid.margin_start = form_grid.margin_end = form_grid.margin_top = form_grid.margin_bottom = 30;
        form_grid.row_spacing = 12;
        form_grid.column_spacing = 20;

        var ssh_grid = new Gtk.Grid ();
        ssh_grid.margin_start = ssh_grid.margin_end = ssh_grid.margin_top = ssh_grid.margin_bottom = 30;
        ssh_grid.row_spacing = 12;
        ssh_grid.column_spacing = 20;

        var ssh_switch_grid = new Gtk.Grid ();
        ssh_switch_grid.halign = Gtk.Align.CENTER;
        ssh_switch_grid.column_spacing = 20;
        ssh_switch_grid.margin_bottom = 12;

        var title_label = new Query.Partials.LabelForm (_("Connection Name:"));
        title_entry = new Query.Partials.Entry (_("Connection's name"), _("New Connection"));
        title_entry.changed.connect (() => {
            header_title.label = title_entry.text;
        });
        form_grid.attach (title_label, 0, 0, 1, 1);
        form_grid.attach (title_entry, 1, 0, 1, 1);

        var db_type_label = new Query.Partials.LabelForm (_("Database Type:"));
        var list_store = new Gtk.ListStore (1, typeof (string));

        for (int i = 0; i < db_types.size; i++) {
            Gtk.TreeIter iter;
            list_store.append (out iter);
            list_store.set (iter, Column.DBTYPE, db_types[i]);
        }

        db_type_entry = new Gtk.ComboBox.with_model (list_store);
        var cell = new Gtk.CellRendererText ();
        db_type_entry.pack_start (cell, false);

        db_type_entry.set_attributes (cell, "text", Column.DBTYPE);
        db_type_entry.set_active (0);
        db_type_entry.changed.connect (() => {
            db_type_changed ();
        });

        form_grid.attach (db_type_label, 0, 1, 1, 1);
        form_grid.attach (db_type_entry, 1, 1, 1, 1);

        db_host_label = new Query.Partials.LabelForm (_("Host:"));
        db_host_entry = new Query.Partials.Entry ("127.0.0.1", null);

        form_grid.attach (db_host_label, 0, 2, 1, 1);
        form_grid.attach (db_host_entry, 1, 2, 1, 1);

        db_name_label = new Query.Partials.LabelForm (_("Database Name:"));
        db_name_entry = new Query.Partials.Entry ("", null);
        db_name_entry.changed.connect (change_sensitivity);

        form_grid.attach (db_name_label, 0, 3, 1, 1);
        form_grid.attach (db_name_entry, 1, 3, 1, 1);

        db_username_label = new Query.Partials.LabelForm (_("Username:"));
        db_username_entry = new Query.Partials.Entry ("", null);

        form_grid.attach (db_username_label, 0, 4, 1, 1);
        form_grid.attach (db_username_entry, 1, 4, 1, 1);

        db_password_label = new Query.Partials.LabelForm (_("Password:"));
        db_password_entry = new Query.Partials.Entry ("", null);
        db_password_entry.visibility = false;
        db_password_entry.set_icon_from_icon_name (Gtk.EntryIconPosition.SECONDARY, "view-reveal-symbolic");
        db_password_entry.set_icon_tooltip_text (Gtk.EntryIconPosition.SECONDARY, _("Show password"));
        db_password_entry.icon_press.connect ((pos) => {
            if (pos == Gtk.EntryIconPosition.SECONDARY) {
                db_password_entry.visibility = !db_password_entry.visibility;
            }
            if (db_password_entry.visibility) {
                db_password_entry.set_icon_from_icon_name (Gtk.EntryIconPosition.SECONDARY, "view-conceal-symbolic");
                db_password_entry.set_icon_tooltip_text (Gtk.EntryIconPosition.SECONDARY, _("Hide password"));
            } else {
                db_password_entry.set_icon_from_icon_name (Gtk.EntryIconPosition.SECONDARY, "view-reveal-symbolic");
                db_password_entry.set_icon_tooltip_text (Gtk.EntryIconPosition.SECONDARY, _("Show password"));
            }
        });

        form_grid.attach (db_password_label, 0, 5, 1, 1);
        form_grid.attach (db_password_entry, 1, 5, 1, 1);

        db_port_label = new Query.Partials.LabelForm (_("Port:"));
        db_port_entry = new Query.Partials.Entry ("3306", null);

        form_grid.attach (db_port_label, 0, 6, 1, 1);
        form_grid.attach (db_port_entry, 1, 6, 1, 1);

        ssl_switch_label = new Query.Partials.LabelForm (_("Use SSL:"));
        ssl_switch = new Gtk.Switch ();
        ssl_switch_container = new Gtk.Grid ();
        ssl_switch_container.attach (ssl_switch, 0, 0, 1, 1);
        ssl_switch.set_state (false);

        form_grid.attach (ssl_switch_label, 0, 7, 1, 1);
        form_grid.attach (ssl_switch_container, 1, 7, 1, 1);

        db_file_label = new Query.Partials.LabelForm (_("File Path:"));
        db_file_entry = new Gtk.Entry ();
        db_file_entry.hexpand = true;
        
        var db_file_btn = new Gtk.Button.from_icon_name ("folder-open-symbolic");
        db_file_btn.clicked.connect (() => {
            var chooser = new Gtk.FileChooserNative (
                _("Select Your SQLite File"),
                window,
                Gtk.FileChooserAction.OPEN,
                _("Open"),
                _("Cancel")
            );
            var filter = new Gtk.FileFilter ();
            filter.name = "Database File";
            filter.add_pattern ("*.db");
            filter.add_pattern ("*.sqlite");
            filter.add_pattern ("*.sqlite3");
            chooser.add_filter (filter);

            chooser.response.connect ((response_id) => {
                if (response_id == Gtk.ResponseType.ACCEPT) {
                    var file = chooser.get_file ();
                    db_file_entry.text = file.get_path ();
                    change_sensitivity ();
                }
                chooser.destroy ();
            });
            chooser.show ();
        });

        db_file_entry.changed.connect (change_sensitivity);

        db_file_container = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        db_file_container.append (db_file_entry);
        db_file_container.append (db_file_btn);

        form_grid.attach (db_file_label, 0, 7, 1, 1);
        form_grid.attach (db_file_container, 1, 7, 1, 1);
        db_file_label.visible = false;
        db_file_container.visible = false;

        ssh_switch = new Gtk.Switch ();
        ssh_switch_container = new Gtk.Grid ();
        ssh_switch_container.attach (ssh_switch, 0, 0, 1, 1);
        ssh_switch_label = new Query.Partials.LabelForm (_("Connect via SSH Tunnel:"));

        ssh_switch.notify["active"].connect (() => {
            toggle_ssh_fields (ssh_switch.get_active ());
        });

        ssh_switch_grid.attach (ssh_switch_label, 0, 0, 1, 1);
        ssh_switch_grid.attach (ssh_switch_container, 1, 0, 1, 1);
        ssh_grid.attach (ssh_switch_grid, 0, 0, 2, 1);

        ssh_host_label = new Query.Partials.LabelForm (_("SSH Host:"));
        ssh_host_entry = new Query.Partials.Entry ("", null);
        ssh_grid.attach (ssh_host_label, 0, 2, 1, 1);
        ssh_grid.attach (ssh_host_entry, 1, 2, 1, 1);

        ssh_username_label = new Query.Partials.LabelForm (_("SSH Username:"));
        ssh_username_entry = new Query.Partials.Entry ("", null);
        ssh_grid.attach (ssh_username_label, 0, 3, 1, 1);
        ssh_grid.attach (ssh_username_entry, 1, 3, 1, 1);

        ssh_password_label = new Query.Partials.LabelForm (_("SSH Password:"));
        ssh_password_entry = new Query.Partials.Entry ("", null);
        ssh_password_entry.visibility = false;
        ssh_password_entry.set_icon_from_icon_name (Gtk.EntryIconPosition.SECONDARY, "view-reveal-symbolic");
        ssh_password_entry.set_icon_tooltip_text (Gtk.EntryIconPosition.SECONDARY, _("Show password"));
        ssh_password_entry.icon_press.connect ((pos) => {
            if (pos == Gtk.EntryIconPosition.SECONDARY) {
                ssh_password_entry.visibility = !ssh_password_entry.visibility;
            }
            if (ssh_password_entry.visibility) {
                ssh_password_entry.set_icon_from_icon_name (Gtk.EntryIconPosition.SECONDARY, "view-conceal-symbolic");
                ssh_password_entry.set_icon_tooltip_text (Gtk.EntryIconPosition.SECONDARY, _("Hide password"));
            } else {
                ssh_password_entry.set_icon_from_icon_name (Gtk.EntryIconPosition.SECONDARY, "view-reveal-symbolic");
                ssh_password_entry.set_icon_tooltip_text (Gtk.EntryIconPosition.SECONDARY, _("Show password"));
            }
        });
        ssh_grid.attach (ssh_password_label, 0, 4, 1, 1);
        ssh_grid.attach (ssh_password_entry, 1, 4, 1, 1);

        ssh_port_label = new Query.Partials.LabelForm (_("SSH Port:"));
        ssh_port_entry = new Query.Partials.Entry (_("Optional"), null);
        ssh_grid.attach (ssh_port_label, 0, 5, 1, 1);
        ssh_grid.attach (ssh_port_entry, 1, 5, 1, 1);

        ssh_identity_file_label = new Query.Partials.LabelForm (_("SSH Identity"));
        ssh_identity_file_entry = new Gtk.Entry ();
        ssh_identity_file_entry.text = this.get_default_ssh_identity_filename ();
        ssh_identity_file_entry.changed.connect (this.verify_ssh_file_entry);
        
        var ssh_identity_btn = new Gtk.Button.from_icon_name ("folder-open-symbolic");
        ssh_identity_btn.clicked.connect (() => {
            var chooser = new Gtk.FileChooserNative (
                _("Select Your Identity File"),
                window,
                Gtk.FileChooserAction.OPEN,
                _("Open"),
                _("Cancel")
            );
            chooser.response.connect ((response_id) => {
                if (response_id == Gtk.ResponseType.ACCEPT) {
                    var file = chooser.get_file ();
                    ssh_identity_file_entry.text = file.get_path ();
                    this.verify_ssh_file_entry ();
                }
                chooser.destroy ();
            });
            chooser.show ();
        });

        ssh_identity_file_container = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        ssh_identity_file_container.append (ssh_identity_file_entry);
        ssh_identity_file_container.append (ssh_identity_btn);

        ssh_grid.attach (ssh_identity_file_label, 0, 6, 1, 1);
        ssh_grid.attach (ssh_identity_file_container, 1, 6, 1, 1);

        ssh_pubkey_file_label = new Query.Partials.LabelForm (_("SSH Public Key"));
        ssh_pubkey_file_entry = new Gtk.Entry ();
        ssh_pubkey_file_entry.text = this.get_default_ssh_pubkey_filename ();
        ssh_pubkey_file_entry.changed.connect (this.verify_ssh_file_entry);

        var ssh_pubkey_btn = new Gtk.Button.from_icon_name ("folder-open-symbolic");
        ssh_pubkey_btn.clicked.connect (() => {
            var chooser = new Gtk.FileChooserNative (
                _("Select Your Public Key File"),
                window,
                Gtk.FileChooserAction.OPEN,
                _("Open"),
                _("Cancel")
            );
            chooser.response.connect ((response_id) => {
                if (response_id == Gtk.ResponseType.ACCEPT) {
                    var file = chooser.get_file ();
                    ssh_pubkey_file_entry.text = file.get_path ();
                    this.verify_ssh_file_entry ();
                }
                chooser.destroy ();
            });
            chooser.show ();
        });

        ssh_pubkey_file_container = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        ssh_pubkey_file_container.append (ssh_pubkey_file_entry);
        ssh_pubkey_file_container.append (ssh_pubkey_btn);

        ssh_grid.attach (ssh_pubkey_file_label, 0, 7, 1, 1);
        ssh_grid.attach (ssh_pubkey_file_container, 1, 7, 1, 1);

        infobar_label = new Gtk.Label (infobar_label_missing_private_key);

        infobar = new Gtk.InfoBar ();
        infobar.message_type = Gtk.MessageType.WARNING;
        infobar.get_style_context ().add_class ("inline");
        infobar.add_child (infobar_label);
        infobar.show_close_button = false;
        infobar.add_button (_("Generate SSH Key"), 0);
        infobar.revealed = false;

        infobar.response.connect ((response) => {
            if (response == 0) {
                try {
                    ssh_switch.active = false;
                    AppInfo.launch_default_for_uri (
                        "https://help.github.com/articles/generating-a-new-ssh-key-and-adding-it-to-the-ssh-agent/",
                        null
                    );
                } catch (Error e) {
                    warning ("%s\n", e.message);
                }
            }
        });
        ssh_grid.attach (infobar, 0, 8, 2, 1);

        var stack_grid = new Gtk.Grid ();
        stack_grid.hexpand = true;
        stack_grid.vexpand = true;
        stack_grid.margin_top = 20;

        var stackswitcher = new Gtk.StackSwitcher ();
        stackswitcher.halign = Gtk.Align.CENTER;
        stack_grid.attach (stackswitcher, 0, 0, 1, 1);

        var stack = new Gtk.Stack ();
        stack.hexpand = true;
        stack.vexpand = true;
        stackswitcher.stack = stack;

        stack.add_titled (form_grid, "connection", _("Connection"));
        stack.add_titled (ssh_grid, "ssh", _("SSH Tunnel"));
        stack_grid.attach (stack, 0, 1, 1, 1);

        body.append (stack_grid);

        spinner = new Gtk.Spinner ();
        response_msg = new Query.Partials.ResponseMessage ();

        body.append (spinner);
        body.append (response_msg);
    }

    private string get_default_ssh_identity_filename () {
        var home_dir = Environment.get_home_dir ();
        return home_dir + "/.ssh/id_rsa";
    }

    private string get_default_ssh_pubkey_filename () {
        var identity_filename = get_default_ssh_identity_filename ();
        return identity_filename + ".pub";
    }

    private void verify_ssh_file_entry () {
        keyfile2 = ssh_identity_file_entry.text;
        keyfile1 = ssh_pubkey_file_entry.text;

        var public_key_exists = File.new_for_path (keyfile1).query_exists ();
        var private_key_exists = File.new_for_path (keyfile2).query_exists ();

        infobar.revealed = ! private_key_exists || ! public_key_exists;

        // missing_public_key message is more specific
        if (! public_key_exists && private_key_exists) {
            infobar_label.set_text (infobar_label_missing_public_key);
        }
        else if (! private_key_exists) {
            infobar_label.set_text (infobar_label_missing_private_key);
        }
    }

    private void toggle_ssh_fields (bool toggle) {
        if (toggle) {
            this.verify_ssh_file_entry ();
        }
        else {
            infobar.revealed = false;
        }

        ssh_host_label.visible = toggle;
        ssh_host_entry.visible = toggle;

        ssh_username_label.visible = toggle;
        ssh_username_entry.visible = toggle;

        ssh_password_label.visible = toggle;
        ssh_password_entry.visible = toggle;

        ssh_port_label.visible = toggle;
        ssh_port_entry.visible = toggle;

        ssh_identity_file_label.visible = toggle;
        ssh_identity_file_container.visible = toggle;

        ssh_pubkey_file_label.visible = toggle;
        ssh_pubkey_file_container.visible = toggle;
    }

    private void build_actions () {
        cancel_button = new Query.Partials.ButtonClass (_("Close"), null);
        cancel_button.clicked.connect (() => {
            if (connection_manager != null) {
                connection_manager.ssh_tunnel_close (Log.FILE + ":" + Log.LINE.to_string ());
            }
            close_dialog ();
        });

        save_button = new Query.Partials.ButtonClass (_("Save Connection"), null);
        save_button.clicked.connect (() => {
            save_connection.begin ();
        });

        test_button = new Query.Partials.ButtonClass (_("Test Connection"), null);
        test_button.clicked.connect (() => {
            if (db_types[db_type_entry.get_active ()] != "SQLite" && db_username_entry.text == "") {
                write_response (_("A username is required in order to connect!"));
                return;
            }

            if (ssh_switch.active) {
                open_ssh_connection.begin (false);
            } else {
                test_connection.begin ();
            }
        });

        connect_button = new Query.Partials.ButtonClass (_("Connect"), "suggested-action");
        connect_button.clicked.connect (() => {
            if (db_types[db_type_entry.get_active ()] != "SQLite" && db_username_entry.text == "") {
                write_response (_("A username is required in order to connect!"));
                return;
            }

            debug ("init connection");
            if (ssh_switch.active) {
                open_ssh_connection.begin (true);
            } else {
                init_connection.begin ();
            }
        });

        var footer_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 12);
        footer_box.margin_start = footer_box.margin_end = footer_box.margin_bottom = 24;
        footer_box.margin_top = 12;
        footer_box.halign = Gtk.Align.CENTER;

        footer_box.append (cancel_button);
        footer_box.append (test_button);
        footer_box.append (save_button);
        footer_box.append (connect_button);

        main_box.append (footer_box);

        set_child (main_box);
    }

    private async void populate_data () {
        if (window.data_manager.data == null || window.data_manager.data.size == 0) {
            return;
        }

        var update_data = window.data_manager.data;
        string? old_password = "";

        try {
            old_password = yield password_mngr.get_password_async (update_data["id"]);
        } catch (Error e) {
            debug ("Unable to get the password from libsecret");
        }

        connection_id.text = update_data["id"];
        title_entry.text = update_data["title"];

        var color = Gdk.RGBA ();
        color.parse (update_data["color"]);
        color_picker.rgba = color;

        foreach (var entry in db_types.entries) {
            if (entry.value == update_data["type"]) {
                db_type_entry.set_active (entry.key);
            }
        }

        db_host_entry.text = update_data["host"];
        db_name_entry.text = update_data["name"];
        db_username_entry.text = update_data["username"];
        db_password_entry.text = old_password != null ? old_password : "";

        if (update_data["file_path"] != null) {
            db_file_entry.text = update_data["file_path"].replace ("file://", "");
        }

        if (update_data["type"] == "SQLite" && update_data["file_path"] == null) {
            var update_file_path = update_data["host"] + "/" + update_data["name"] + ".db";
            db_file_entry.text = update_file_path;
        }

        if (update_data["port"] != null) {
            db_port_entry.text = update_data["port"];
        }

        if (update_data["has_ssh"] == "true") {
            string? old_ssh_password = "";

            try {
                old_ssh_password = yield password_mngr.get_password_async (update_data["id"] + "9999");
            } catch (Error e) {
                debug ("Unable to get the password from libsecret");
            }

            ssh_switch.active = bool.parse (update_data["has_ssh"]);

            ssh_host_entry.text = (update_data["ssh_host"] != null) ? update_data["ssh_host"] : "";
            ssh_username_entry.text = (update_data["ssh_username"] != null) ? update_data["ssh_username"] : "";
            ssh_password_entry.text = (old_ssh_password != null) ? old_ssh_password : "";
            ssh_port_entry.text = (update_data["ssh_port"] != null) ? update_data["ssh_port"] : "";
            if (update_data["ssh_identity_file"] != null) {
                ssh_identity_file_entry.text = update_data["ssh_identity_file"];
            }
            if (update_data["ssh_pubkey_file"] != null) {
                ssh_pubkey_file_entry.text = update_data["ssh_pubkey_file"];
            }
        }

        if (update_data["use_ssl"] != null) {
            ssl_switch.set_state (update_data["use_ssl"] == "true");
        }
    }

    private void db_type_changed () {
        var toggle = db_type_entry.get_active () == 3 ? true : false;
        toggle_database_info (toggle);
        change_sensitivity ();

        if (db_type_entry.get_active () == 2) {
            db_port_entry.placeholder_text = "5432";
        } else {
            db_port_entry.placeholder_text = "3306";
        }
    }

    private void toggle_database_info (bool toggle) {
        db_file_label.visible = toggle;
        db_file_container.visible = toggle;

        db_host_label.visible = !toggle;
        db_host_entry.visible = !toggle;
        db_name_label.visible = !toggle;
        db_name_entry.visible = !toggle;
        db_username_label.visible = !toggle;
        db_username_entry.visible = !toggle;
        db_password_label.visible = !toggle;
        db_password_entry.visible = !toggle;
        db_port_label.visible = !toggle;
        db_port_entry.visible = !toggle;
        ssl_switch_label.visible = !toggle;
        ssl_switch.visible = !toggle;

        if (toggle) ssh_switch.active = false;

        ssh_switch_container.visible = !toggle;
        ssh_switch_label.visible = !toggle;
    }

    private void change_sensitivity () {
        if (db_type_entry.get_active () != 3
            || (db_type_entry.get_active () == 3
            && db_file_entry.text != "")
        ) {
            test_button.sensitive = true;
            connect_button.sensitive = true;
            return;
        }

        test_button.sensitive = false;
        connect_button.sensitive = false;
    }

    private async void toggle_buttons (bool status) {
        test_button.sensitive = status;
        connect_button.sensitive = status;
        cancel_button.sensitive = status;
        save_button.sensitive = status;
    }


    public void test_connection_callback () {
        test_connection.begin ();
    }

    public void init_connection_callback () {
        init_connection.begin ();
    }

    public async void open_ssh_connection (bool is_real) throws ThreadError {
        yield toggle_spinner (true);
        write_response (_("Opening SSH Tunnel\u2026"));

        var data = package_data ();
        connection_manager = new Query.Services.ConnectionManager (window, data);

        if (is_real) {
            connection_manager.ssh_tunnel_ready.connect (init_connection_callback);
        } else {
            connection_manager.ssh_tunnel_ready.connect (test_connection_callback);
        }

        SourceFunc callback = open_ssh_connection.callback;
        new Thread <void*> (null, () => {
            try {
                connection_manager.ssh_tunnel_init (is_real);
            } catch (Error e) {
                write_response (e.message);
            }

            Idle.add ((owned) callback);
            Thread.exit (null);

            return null;
        });

        yield;

        toggle_spinner.begin (false);
    }

    private async void test_connection () throws ThreadError {
        if (Thread.supported () == false) {
            error ("Threads are not supported!");
        }

        yield toggle_spinner (true);
        write_response (_("Testing Connection\u2026"));

        if (connection_manager == null) {
            connection_manager = new Query.Services.ConnectionManager (window, package_data ());
        }

        SourceFunc callback = test_connection.callback;
        new Thread <void*> (null, () => {
            try {
                connection_manager.test ();
            } catch (Error e) {
                write_response (e.message);
            }

            Idle.add ((owned) callback);
            Thread.exit (null);

            return null;
        });

        yield;

        write_response (_("Successfully Connected!"));
        connection_manager = null;
        yield toggle_spinner (false);
    }

    private async void save_connection () {
        var data = package_data ();

        yield toggle_spinner (true);
        write_response (_("Saving Connection\u2026"));

        yield window.main.library.check_add_item (data);

        yield toggle_spinner (false);
        write_response (_("Connection Saved!"));
    }

    private async void init_connection () {
        var data = package_data ();
        var result = new Gee.HashMap<string, string> ();

        yield toggle_spinner (true);
        write_response (_("Connecting\u2026"));

        if (connection_manager == null) {
            connection_manager = new Query.Services.ConnectionManager (window, data);
        }

        try {
            result = yield connection_manager.init_connection ();
        } catch (ThreadError e) {
            yield toggle_spinner (false);
            connection_manager = null;
            write_response (e.message);
            return;
        }

        if (result["status"] != "true") {
            yield toggle_spinner (false);
            connection_manager = null;
            write_response (result["msg"]);
            return;
        }

        if (settings.save_quick) {
            yield window.main.library.check_add_item (data);
        }

        window.data_manager.data = data;
        yield window.main.connection_opened (connection_manager);

        close_dialog ();
    }

    private Gee.HashMap<string, string> package_data () {
        var packaged_data = new Gee.HashMap<string, string> ();

        packaged_data.set ("id", connection_id.text);
        packaged_data.set ("title", title_entry.text);
        packaged_data.set ("color", color_picker.rgba.to_string ());
        packaged_data.set ("type", db_types[db_type_entry.get_active ()]);
        packaged_data.set ("host", db_host_entry.text);
        packaged_data.set ("name", db_name_entry.text);
        packaged_data.set ("file_path", db_file_entry.text != "" ? "file://" + db_file_entry.text : "");
        packaged_data.set ("username", db_username_entry.text);
        packaged_data.set ("password", db_password_entry.text);
        packaged_data.set ("port", db_port_entry.text);

        packaged_data.set ("has_ssh", ssh_switch.active.to_string ());
        packaged_data.set ("ssh_host", ssh_switch.active ? ssh_host_entry.text : "");
        packaged_data.set ("ssh_username", ssh_switch.active ? ssh_username_entry.text : "");
        packaged_data.set ("ssh_password", ssh_switch.active ? ssh_password_entry.text : "");
        packaged_data.set ("ssh_port", ssh_switch.active ? ssh_port_entry.text : "");
        packaged_data.set ("ssh_identity_file", ssh_identity_file_entry.text);
        packaged_data.set ("ssh_pubkey_file", ssh_pubkey_file_entry.text);

        packaged_data.set ("use_ssl", ssl_switch.active.to_string ());

        return packaged_data;
    }

    public async void toggle_spinner (bool type) {
        yield toggle_buttons (!type);

        if (type == true) {
            spinner.start ();
            return;
        }

        spinner.stop ();
    }

    private void close_dialog () {
        if (window != null && window.connection_dialog == this) {
            window.connection_dialog = null;
        }
        close ();
    }

    public void write_response (string? response_text) {
        response_msg.label = response_text;
    }
}
