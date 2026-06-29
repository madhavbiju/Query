/*
 * Copyright (c) 2020 Alecaddd (https://alecaddd.com)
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

public class Query.Partials.DataBasePanel : Gtk.Box {
    public weak Query.Window window { get; construct; }

    private Gtk.Label title;
    private Query.Partials.Entry db_entry;
    private Gtk.Stack button_stack;
    private Gtk.Button button_save;
    private Gtk.Button button_edit;
    private Gtk.Button button_cancel;
    private Gtk.Spinner spinner;
    private Gtk.Revealer revealer;

    public bool reveal {
        get {
            return revealer.reveal_child;
        }
        set {
            revealer.reveal_child = value;
            spinner.stop ();
            button_cancel.sensitive = true;
        }
    }

    public DataBasePanel (Query.Window main_window) {
        Object (
            orientation: Gtk.Orientation.VERTICAL,
            window: main_window
        );
    }

    construct {
        valign = Gtk.Align.START;
        hexpand = true;

        revealer = new Gtk.Revealer ();
        revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
        revealer.reveal_child = false;
        append (revealer);

        var panel = new Gtk.Grid ();
        panel.margin_top = panel.margin_bottom = panel.margin_start = panel.margin_end = 9;
        panel.get_style_context ().add_class ("database-panel");

        // Title area.
        title = new Gtk.Label ("");
        title.get_style_context ().add_class ("h4");
        title.margin_start = title.margin_end = 3;
        title.margin_top = 6;
        title.ellipsize = Pango.EllipsizeMode.END;

        // Body area.
        var body = new Gtk.Grid ();
        body.margin_top = body.margin_bottom = body.margin_start = body.margin_end = 3;

        db_entry = new Query.Partials.Entry (_("Database name"), null);
        db_entry.margin_top = db_entry.margin_bottom = db_entry.margin_start = db_entry.margin_end = 6;
        db_entry.changed.connect (change_sensitivity);

        body.attach (db_entry, 0, 0, 1, 1);

        // Action buttons area.
        var buttons_area = new Gtk.Grid ();
        buttons_area.hexpand = true;
        buttons_area.get_style_context ().add_class ("database-panel-bottom");

        button_cancel = new Gtk.Button.with_label (_("Cancel"));
        button_cancel.clicked.connect (() => {
            window.main.database_schema.hide_database_panel ();
        });
        button_cancel.margin_top = button_cancel.margin_bottom = button_cancel.margin_start = button_cancel.margin_end = 9;

        button_save = new Gtk.Button.with_label (_("Save"));
        button_save.get_style_context ().add_class ("suggested-action");
        button_save.margin_top = button_save.margin_bottom = button_save.margin_start = button_save.margin_end = 9;
        button_save.sensitive = false;
        button_save.clicked.connect (() => {
            window.main.database_schema.create_database.begin (db_entry.text);
        });

        button_edit = new Gtk.Button.with_label (_("Edit"));
        button_edit.get_style_context ().add_class ("suggested-action");
        button_edit.margin_top = button_edit.margin_bottom = button_edit.margin_start = button_edit.margin_end = 9;
        button_edit.sensitive = false;
        button_edit.clicked.connect (() => {
            var dialog = new Adw.MessageDialog (window, _("Are you sure you want to edit this Database?"), _("This is a dangerous operation and it might cause data loss, a backup before proceeding is recommended."));
            dialog.add_response ("cancel", _("Cancel"));
            dialog.add_response ("proceed", _("Yes, proceed!"));
            dialog.set_response_appearance ("proceed", Adw.ResponseAppearance.DESTRUCTIVE);
            dialog.default_response = "cancel";

            dialog.response.connect ((response) => {
                if (response == "proceed") {
                    button_cancel.sensitive = false;
                    spinner.start ();
                    button_stack.visible_child_name = "spinner";
                    window.main.database_schema.edit_database.begin (db_entry.text);
                }
                dialog.destroy ();
            });
            dialog.present ();
        });

        spinner = new Gtk.Spinner ();
        spinner.hexpand = true;
        spinner.vexpand = true;
        spinner.halign = Gtk.Align.CENTER;
        spinner.valign = Gtk.Align.CENTER;

        button_stack = new Gtk.Stack ();
        button_stack.hexpand = false;
        button_stack.vexpand = false;
        button_stack.add_named (button_save, "new");
        button_stack.add_named (button_edit, "edit");
        button_stack.add_named (spinner, "spinner");

        var separator = new Gtk.Separator (Gtk.Orientation.HORIZONTAL);
        separator.hexpand = true;
        separator.halign = Gtk.Align.CENTER;

        buttons_area.attach (button_cancel, 0, 0);
        buttons_area.attach (separator, 1, 0);
        buttons_area.attach (button_stack, 2, 0);

        panel.attach (title, 0, 0);
        panel.attach (body, 0, 1);
        panel.attach (buttons_area, 0, 2);

        revealer.set_child (panel);
    }

    private void change_sensitivity () {
        button_save.sensitive = db_entry.text != "";
        button_edit.sensitive = db_entry.text != "";
    }

    public void new_database () {
        spinner.stop ();
        button_cancel.sensitive = true;
        title.label = _("Create a new Database");
        db_entry.text = "";
        button_stack.visible_child_name = "new";
    }

    public void edit_database (string name) {
        spinner.stop ();
        button_cancel.sensitive = true;
        title.label = _("Edit Database");
        db_entry.text = name;
        button_stack.visible_child_name = "edit";
    }
}
