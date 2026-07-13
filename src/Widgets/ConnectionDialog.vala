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
    private Adw.HeaderBar header_bar;
    private Adw.ToolbarView toolbar_view;

    public Query.Partials.ButtonClass test_button;
    public Query.Partials.ButtonClass connect_button;
    private Query.Partials.ButtonClass cancel_button;
    private Query.Partials.ButtonClass save_button;

    private Gtk.ColorDialogButton color_picker;
    private Adw.ActionRow ssh_warning_row;
    private Gtk.Box status_box;
    private string infobar_label_missing_private_key = _("Missing SSH Key file!");
    private string infobar_label_missing_public_key = _("Missing SSH public key!");

    private Gtk.Entry connection_id;
    private Adw.EntryRow title_entry;
    private Gee.HashMap<int, string> db_types;
    private Adw.ComboRow db_type_entry;
    private Adw.EntryRow db_host_entry;
    private Adw.EntryRow db_name_entry;
    private Adw.EntryRow db_username_entry;
    private Adw.PasswordEntryRow db_password_entry;
    private Adw.EntryRow db_port_entry;
    private Adw.EntryRow db_file_entry;
    private Adw.ActionRow ssl_row;

    private Gtk.Switch ssl_switch;
    private Gtk.Switch ssh_switch;
    private Adw.EntryRow ssh_host_entry;
    private Adw.EntryRow ssh_username_entry;
    private Adw.PasswordEntryRow ssh_password_entry;
    private Adw.EntryRow ssh_port_entry;
    private Adw.EntryRow ssh_identity_file_entry;
    private Adw.EntryRow ssh_pubkey_file_entry;

    private Gtk.Spinner spinner;
    private Query.Partials.ResponseMessage response_msg;

    enum Action {
        TEST,
        SAVE,
        CANCEL,
        CONNECT
    }

    public ConnectionDialog (Query.Window? parent) {
        Object (
            title: _("New Connection"),
            window: parent,
            content_width: 540,
            content_height: -1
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

    private int get_active_db_type () {
        return (int) db_type_entry.selected;
    }

    private void build_content () {
        toolbar_view = new Adw.ToolbarView ();

        header_bar = new Adw.HeaderBar ();
        header_bar.show_start_title_buttons = false;
        header_bar.show_end_title_buttons = false;
        var color_dialog = new Gtk.ColorDialog ();
        color_dialog.with_alpha = false;
        color_dialog.title = _("Select connection color");
        color_picker = new Gtk.ColorDialogButton (color_dialog);
        var init_color = Gdk.RGBA ();
        init_color.parse ("#dedede");
        color_picker.rgba = init_color;
        color_picker.can_focus = false;
        color_picker.set_tooltip_text (_("Select connection color"));

        toolbar_view.add_top_bar (header_bar);

        main_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);

        var stack = new Adw.ViewStack ();
        stack.hexpand = true;
        stack.vexpand = false;

        var switcher = new Adw.ViewSwitcher ();
        switcher.stack = stack;
        switcher.policy = Adw.ViewSwitcherPolicy.WIDE;
        header_bar.title_widget = switcher;

        main_box.append (stack);

        db_types = new Gee.HashMap<int, string> ();
        db_types.set (0, "MySQL");
        db_types.set (1, "MariaDB");
        db_types.set (2, "PostgreSQL");
        db_types.set (3, "SQLite");

        var form_page = new Adw.PreferencesPage ();
        var form_group = new Adw.PreferencesGroup ();
        form_group.title = _("General Connection");
        form_page.add (form_group);

        var ssh_page = new Adw.PreferencesPage ();
        var ssh_group = new Adw.PreferencesGroup ();
        ssh_group.title = _("SSH Tunnel Configuration");
        ssh_page.add (ssh_group);

        title_entry = new Adw.EntryRow ();
        title_entry.title = _("Connection Name");
        title_entry.text = _("New Connection");
        title_entry.changed.connect (() => {
            this.title = title_entry.text != "" ? title_entry.text : _("New Connection");
        });
        form_group.add (title_entry);

        db_type_entry = new Adw.ComboRow ();
        db_type_entry.title = _("Database Type");
        var db_model = new Gtk.StringList (null);
        for (int i = 0; i < db_types.size; i++) {
            db_model.append (db_types[i]);
        }
        db_type_entry.model = db_model;
        db_type_entry.selected = 0;
        db_type_entry.notify["selected"].connect (() => {
            db_type_changed ();
        });
        form_group.add (db_type_entry);

        db_host_entry = new Adw.EntryRow ();
        db_host_entry.title = _("Host");
        db_host_entry.text = "127.0.0.1";
        form_group.add (db_host_entry);

        db_name_entry = new Adw.EntryRow ();
        db_name_entry.title = _("Database Name");
        db_name_entry.text = "";
        db_name_entry.changed.connect (change_sensitivity);
        form_group.add (db_name_entry);

        db_username_entry = new Adw.EntryRow ();
        db_username_entry.title = _("Username");
        db_username_entry.text = "";
        db_username_entry.changed.connect (change_sensitivity);
        form_group.add (db_username_entry);

        db_password_entry = new Adw.PasswordEntryRow ();
        db_password_entry.title = _("Password");
        db_password_entry.text = "";
        form_group.add (db_password_entry);

        db_port_entry = new Adw.EntryRow ();
        db_port_entry.title = _("Port");
        db_port_entry.text = "3306";
        form_group.add (db_port_entry);

        ssl_switch = new Gtk.Switch ();
        ssl_switch.set_state (false);
        ssl_switch.valign = Gtk.Align.CENTER;
        ssl_row = new Adw.ActionRow ();
        ssl_row.title = _("Use SSL");
        ssl_row.add_suffix (ssl_switch);
        form_group.add (ssl_row);

        color_picker.valign = Gtk.Align.CENTER;
        var color_row = new Adw.ActionRow ();
        color_row.title = _("Connection Color");
        color_row.add_suffix (color_picker);
        form_group.add (color_row);

        db_file_entry = new Adw.EntryRow ();
        db_file_entry.title = _("Database File");
        db_file_entry.text = "";

        var db_file_btn = new Gtk.Button.from_icon_name ("folder-open-symbolic");
        db_file_btn.valign = Gtk.Align.CENTER;
        db_file_btn.add_css_class ("flat");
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
        db_file_entry.add_suffix (db_file_btn);
        form_group.add (db_file_entry);
        db_file_entry.visible = false;

        ssh_switch = new Gtk.Switch ();
        ssh_switch.valign = Gtk.Align.CENTER;
        ssh_switch.notify["active"].connect (() => {
            toggle_ssh_fields (ssh_switch.get_active ());
        });
        var ssh_switch_row = new Adw.ActionRow ();
        ssh_switch_row.title = _("Connect via SSH Tunnel");
        ssh_switch_row.add_suffix (ssh_switch);
        ssh_group.add (ssh_switch_row);

        ssh_host_entry = new Adw.EntryRow ();
        ssh_host_entry.title = _("SSH Host");
        ssh_host_entry.text = "";
        ssh_group.add (ssh_host_entry);

        ssh_username_entry = new Adw.EntryRow ();
        ssh_username_entry.title = _("SSH Username");
        ssh_username_entry.text = "";
        ssh_group.add (ssh_username_entry);

        ssh_password_entry = new Adw.PasswordEntryRow ();
        ssh_password_entry.title = _("SSH Password");
        ssh_password_entry.text = "";
        ssh_group.add (ssh_password_entry);

        ssh_port_entry = new Adw.EntryRow ();
        ssh_port_entry.title = _("SSH Port");
        ssh_port_entry.text = "";
        ssh_group.add (ssh_port_entry);

        ssh_identity_file_entry = new Adw.EntryRow ();
        ssh_identity_file_entry.title = _("SSH Identity");
        ssh_identity_file_entry.text = this.get_default_ssh_identity_filename ();
        ssh_identity_file_entry.changed.connect (this.verify_ssh_file_entry);

        var ssh_identity_btn = new Gtk.Button.from_icon_name ("folder-open-symbolic");
        ssh_identity_btn.valign = Gtk.Align.CENTER;
        ssh_identity_btn.add_css_class ("flat");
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
        ssh_identity_file_entry.add_suffix (ssh_identity_btn);
        ssh_group.add (ssh_identity_file_entry);

        ssh_pubkey_file_entry = new Adw.EntryRow ();
        ssh_pubkey_file_entry.title = _("SSH Public Key");
        ssh_pubkey_file_entry.text = this.get_default_ssh_pubkey_filename ();
        ssh_pubkey_file_entry.changed.connect (this.verify_ssh_file_entry);

        var ssh_pubkey_btn = new Gtk.Button.from_icon_name ("folder-open-symbolic");
        ssh_pubkey_btn.valign = Gtk.Align.CENTER;
        ssh_pubkey_btn.add_css_class ("flat");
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
        ssh_pubkey_file_entry.add_suffix (ssh_pubkey_btn);
        ssh_group.add (ssh_pubkey_file_entry);

        ssh_warning_row = new Adw.ActionRow ();
        ssh_warning_row.title = infobar_label_missing_private_key;
        ssh_warning_row.add_css_class ("warning");

        var generate_ssh_btn = new Gtk.Button.with_label (_("Generate SSH Key"));
        generate_ssh_btn.valign = Gtk.Align.CENTER;
        generate_ssh_btn.add_css_class ("flat");
        generate_ssh_btn.clicked.connect (() => {
            try {
                ssh_switch.active = false;
                AppInfo.launch_default_for_uri (
                    "https://help.github.com/articles/generating-a-new-ssh-key-and-adding-it-to-the-ssh-agent/",
                    null
                );
            } catch (Error e) {
                warning ("%s\n", e.message);
            }
        });
        ssh_warning_row.add_suffix (generate_ssh_btn);
        ssh_warning_row.visible = false;
        ssh_group.add (ssh_warning_row);

        var page_conn = stack.add_titled (form_page, "connection", _("Connection"));
        page_conn.icon_name = "network-server-symbolic";
        var page_ssh = stack.add_titled (ssh_page, "ssh", _("SSH Tunnel"));
        page_ssh.icon_name = "channel-secure-symbolic";

        status_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        status_box.margin_start = status_box.margin_end = 12;
        status_box.visible = false;
        spinner = new Gtk.Spinner ();
        response_msg = new Query.Partials.ResponseMessage ();
        response_msg.margin_bottom = 0;

        status_box.append (spinner);
        status_box.append (response_msg);
        main_box.append (status_box);
        toolbar_view.content = main_box;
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
        string keyfile_private = ssh_identity_file_entry.text;
        string keyfile_public = ssh_pubkey_file_entry.text;

        var public_key_exists = File.new_for_path (keyfile_public).query_exists ();
        var private_key_exists = File.new_for_path (keyfile_private).query_exists ();

        ssh_warning_row.visible = ! private_key_exists || ! public_key_exists;

        if (! public_key_exists && private_key_exists) {
            ssh_warning_row.title = infobar_label_missing_public_key;
        } else if (! private_key_exists) {
            ssh_warning_row.title = infobar_label_missing_private_key;
        }
    }

    private void toggle_ssh_fields (bool toggle) {
        if (toggle) {
            this.verify_ssh_file_entry ();
        }
        else {
            ssh_warning_row.visible = false;
        }

        ssh_host_entry.visible = toggle;
        ssh_username_entry.visible = toggle;
        ssh_password_entry.visible = toggle;
        ssh_port_entry.visible = toggle;
        ssh_identity_file_entry.visible = toggle;
        ssh_pubkey_file_entry.visible = toggle;
    }

    private void build_actions () {
        cancel_button = new Query.Partials.ButtonClass (_("Close"), null);
        cancel_button.clicked.connect (() => {
            if (connection_manager != null) {
                connection_manager.ssh_tunnel_close (Log.FILE + ":" + Log.LINE.to_string ());
            }
            close_dialog ();
        });
        header_bar.pack_start (cancel_button);

        save_button = new Query.Partials.ButtonClass (_("Save Connection"), null);
        save_button.clicked.connect (() => {
            save_connection.begin ();
        });

        test_button = new Query.Partials.ButtonClass (_("Test Connection"), null);
        test_button.clicked.connect (() => {
            if (db_types[get_active_db_type ()] != "SQLite" && db_username_entry.text == "") {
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
            if (db_types[get_active_db_type ()] != "SQLite" && db_username_entry.text == "") {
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
        header_bar.pack_end (connect_button);

        var footer_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 12);
        footer_box.halign = Gtk.Align.CENTER;
        footer_box.margin_start = footer_box.margin_end = 16;
        footer_box.margin_top = 12;
        footer_box.margin_bottom = 24;

        footer_box.append (test_button);
        footer_box.append (save_button);

        main_box.append (footer_box);

        set_child (toolbar_view);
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
        this.title = title_entry.text != "" ? title_entry.text : _("New Connection");

        var color = Gdk.RGBA ();
        color.parse (update_data["color"]);
        color_picker.rgba = color;

        foreach (var entry in db_types.entries) {
            if (entry.value == update_data["type"]) {
                db_type_entry.selected = entry.key;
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
        var toggle = get_active_db_type () == 3 ? true : false;
        toggle_database_info (toggle);
        change_sensitivity ();

        if (get_active_db_type () == 2) {
            db_port_entry.text = "5432";
        } else {
            db_port_entry.text = "3306";
        }
    }

    private void toggle_database_info (bool toggle) {
        db_file_entry.visible = toggle;

        db_host_entry.visible = !toggle;
        db_name_entry.visible = !toggle;
        db_username_entry.visible = !toggle;
        db_password_entry.visible = !toggle;
        db_port_entry.visible = !toggle;
        ssl_row.visible = !toggle;

        if (toggle) ssl_switch.active = false;
    }

    private void change_sensitivity () {
        if (get_active_db_type () != 3
            || (get_active_db_type () == 3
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
        packaged_data.set ("color", color_picker.get_rgba ().to_string ());
        packaged_data.set ("type", db_types[get_active_db_type ()]);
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
            status_box.visible = true;
            spinner.start ();
            return;
        }

        spinner.stop ();
        status_box.visible = (response_msg.label != null && response_msg.label != "");
    }

    private void close_dialog () {
        if (window != null && window.connection_dialog == this) {
            window.connection_dialog = null;
        }
        close ();
    }

    public void write_response (string? response_text) {
        response_msg.label = response_text;
        status_box.visible = (response_text != null && response_text != "");
    }
}
