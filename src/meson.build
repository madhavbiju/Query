conf_data = configuration_data()
conf_data.set('PROJECT_NAME', application_id)
conf_data.set('GETTEXT_PACKAGE', meson.project_name())
conf_data.set('LOCALEDIR', get_option('prefix') / get_option('localedir'))
conf_data.set('VERSION', meson.project_version())

config_header = configure_file(
    input: 'config.vala.in',
    output: 'config.vala',
    configuration: conf_data
)


# Create a new executable, list the files we want to compile, list the dependencies we need, and install
libgda_dep = dependency('libgda-6.0', required: false)
if libgda_dep.found()
    vala_args += ['-D', 'LIBGDA_6_0']
else
    libgda_dep = dependency('libgda-5.0', required: true)
    vala_args += ['-D', 'LIBGDA_5_0']
endif

executable(
    'query',
    'Main.vala',
    'Application.vala',
    'Window.vala',

    'Layouts/HeaderBar.vala',
    'Layouts/Main.vala',
    'Layouts/Library.vala',
    'Layouts/Welcome.vala',
    'Layouts/DataBaseSchema.vala',
    'Layouts/DataBaseView.vala',

    'Layouts/Views/Structure.vala',
    'Layouts/Views/Content.vala',
    'Layouts/Views/Relations.vala',
    'Layouts/Views/Query.vala',

    'Partials/ButtonType.vala',
    'Partials/DataBasePanel.vala',
    'Partials/DatabaseTable.vala',
    'Partials/Helpers.vala',
    'Partials/LibraryItem.vala',
    'Partials/TreeBuilder.vala',

    'Services/Settings.vala',
    'Services/ActionManager.vala',
    'Services/DataManager.vala',
    'Services/ConnectionManager.vala',
    'Services/PasswordManager.vala',
    'Services/UpgradeManager.vala',

    'Services/Types/DataBaseType.vala',
    'Services/Types/MySQL.vala',
    'Services/Types/PostgreSQL.vala',
    'Services/Types/SQLite.vala',

    'Widgets/ConnectionDialog.vala',
    'Widgets/QueryParamsDialog.vala',
    'Widgets/DatabaseSelector.vala',

    asresources,
    config_header,
    dependencies: [
        dependency('gtk4'),
        dependency('libadwaita-1'),
        dependency('glib-2.0'),
        dependency('gee-0.8'),
        dependency('gobject-2.0'),
        dependency('libxml-2.0'),
        libgda_dep,
        dependency('libssh2'),
        dependency('libsecret-1'),
        dependency('gtksourceview-5'),
        m_dep,
        linux_dep
    ],
        vala_args: vala_args,
    install: true
)
