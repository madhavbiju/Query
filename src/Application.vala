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

namespace Query {
    public Query.Services.Settings settings;
    public Query.Services.PasswordManager password_mngr;
    public Query.Services.UpgradeManager upgrade_mngr;
    public Secret.Schema schema;
}

public class Query.Application : Adw.Application {
    public GLib.List <Window> windows;

    construct {
        application_id = Constants.PROJECT_NAME;
        flags |= GLib.ApplicationFlags.HANDLES_OPEN;

        GLib.Intl.setlocale (LocaleCategory.ALL, "");
        GLib.Intl.bindtextdomain (Constants.GETTEXT_PACKAGE, Constants.LOCALEDIR);
        GLib.Intl.bind_textdomain_codeset (Constants.GETTEXT_PACKAGE, "UTF-8");
        GLib.Intl.textdomain (Constants.GETTEXT_PACKAGE);

        schema = new Secret.Schema (Constants.PROJECT_NAME, Secret.SchemaFlags.NONE,
                                 "id", Secret.SchemaAttributeType.INTEGER,
                                 "schema", Secret.SchemaAttributeType.STRING);

        settings = new Query.Services.Settings ();
        password_mngr = new Query.Services.PasswordManager ();
        upgrade_mngr = new Query.Services.UpgradeManager ();

        windows = new GLib.List <Window> ();
    }

    public void new_window () {
        var win = new Query.Window (this);
        this.add_window (win);
        win.present ();
    }

    public override void window_added (Gtk.Window window) {
        windows.append (window as Window);
        base.window_added (window);
    }

    protected override void open (File[] files, string hint) {
        foreach (var file in files) {
            var type = file.query_file_type (FileQueryInfoFlags.NONE);

            switch (type) {
                case FileType.DIRECTORY: // File handle represents a directory.
                    critical (_("Directories are not supported"));
                    continue;

                case FileType.UNKNOWN:   // File's type is unknown
                case FileType.SPECIAL:   // File is a "special" file, such as a socket, fifo, block device, or character device.
                case FileType.MOUNTABLE: // File is a mountable location.
                    critical (_("Don't know what to do"));
                    continue;

                case FileType.REGULAR:       // File handle represents a regular file.
                case FileType.SYMBOLIC_LINK: // File handle represents a symbolic link (Unix systems).
                case FileType.SHORTCUT:      // File is a shortcut (Windows systems).
                    var window = this.add_new_window ();

                    window.main.library.check_open_sqlite_file (file.get_uri (), file.get_basename ());
                    break;

                default:
                    error (_("Something completely unexpected happened"));
            }
        }
    }

    public override void window_removed (Gtk.Window window) {
        windows.remove (window as Window);
        base.window_removed (window);
    }

    private Query.Window add_new_window () {
        var window = new Query.Window (this);
        this.add_window (window);
        window.present ();
        return window;
    }

    protected override void startup () {
        base.startup ();

        var css_provider = new Gtk.CssProvider ();
        css_provider.load_from_resource ("/com/github/madhavbiju/query/stylesheet.css");
        var display = Gdk.Display.get_default ();
        Gtk.StyleContext.add_provider_for_display (
            display, css_provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        );

        var icon_theme = Gtk.IconTheme.get_for_display (display);
        icon_theme.add_search_path ("data/assets/icons");
        icon_theme.add_search_path ("data/assets/icons/actions");
        icon_theme.add_search_path ("data/assets/icons/status");

        Adw.StyleManager.get_default ().color_scheme = Adw.ColorScheme.DEFAULT;
    }

    protected override void activate () {
        this.add_new_window ();
    }
}
