# Installed by jh7110-desktop-ubuntu into /etc/profile.d (read at every login, including
# the desktop session that LightDM starts).
# The desktop runs without a GPU, so make GTK 4 apps and WebKit (GNOME Web) draw in software.
# Without these, GNOME Web fails with "Problem Displaying Page" on this board.
export GSK_RENDERER=cairo
export WEBKIT_DISABLE_DMABUF_RENDERER=1
export WEBKIT_DISABLE_COMPOSITING_MODE=1
