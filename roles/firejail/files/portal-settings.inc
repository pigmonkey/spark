# Allow reading appearance settings, like the light or dark color scheme, from
# the desktop portal, and hearing when they change.
dbus-user.call org.freedesktop.portal.Desktop=org.freedesktop.portal.Settings.*@/org/freedesktop/portal/desktop
dbus-user.broadcast org.freedesktop.portal.Desktop=org.freedesktop.portal.Settings.SettingChanged@/org/freedesktop/portal/desktop
