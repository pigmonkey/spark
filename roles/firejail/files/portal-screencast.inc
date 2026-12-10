# Allow screen sharing through the desktop portal, but no other portal.
# Other portals, like the file chooser, run outside the jail and return paths
# the jail cannot see. Portal properties stay unreadable, so apps that check
# the file chooser's version fall back to their own.
dbus-user.call org.freedesktop.portal.Desktop=org.freedesktop.portal.ScreenCast.*@/org/freedesktop/portal/desktop
dbus-user.call org.freedesktop.portal.Desktop=org.freedesktop.portal.Request.Close@/org/freedesktop/portal/desktop/request/*
dbus-user.call org.freedesktop.portal.Desktop=org.freedesktop.portal.Session.Close@/org/freedesktop/portal/desktop/session/*
dbus-user.broadcast org.freedesktop.portal.Desktop=@/org/freedesktop/portal/desktop/*
