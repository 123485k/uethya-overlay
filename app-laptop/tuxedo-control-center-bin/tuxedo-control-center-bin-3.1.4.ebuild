# Copyright 2021-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RPM_COMPRESS_TYPE=xz
inherit rpm systemd udev xdg-utils

MY_PN="${PN/-bin/}"

DESCRIPTION="Tool to control performance, energy, fan and comfort settings on TUXEDO laptops"
HOMEPAGE="https://github.com/tuxedocomputers/tuxedo-control-center"
SRC_URI="https://rpm.tuxedocomputers.com/opensuse/16.0/x86_64/${MY_PN}_${PV}.rpm"

S="${WORKDIR}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="-* ~amd64"

RESTRICT="strip splitdebug"

DEPEND=">=app-laptop/tuxedo-drivers-4.0.0"
# The webcam udev rule and helper script use the system python3 interpreter;
# the Python eclasses do not apply to a prebuilt package.
RDEPEND="
	${DEPEND}
	app-accessibility/at-spi2-core
	>=dev-lang/python-3.11
	dev-libs/libayatana-appindicator
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/mesa[X(+)]
	net-print/cups
	sys-auth/polkit
	virtual/libudev
	virtual/udev
	x11-apps/xrandr
	x11-libs/gdk-pixbuf
	x11-libs/gtk+:3[X]
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libdrm
	x11-libs/libxkbcommon
	x11-libs/libxshmfence
	x11-libs/pango
"
# See bug #827729
BDEPEND="app-arch/xz-utils[extra-filters(+)]"

QA_PREBUILT="opt/tuxedo-control-center/*"

src_prepare() {
	default
	# Installed from data/dist-data via systemd_dounit
	rm -rf usr/lib/systemd || die "could not remove usr/lib/systemd"
	# Unregistered category; extensions must use the X- prefix
	sed -i 's/^Categories=System;TUXEDO;$/Categories=System;X-TUXEDO;/' \
		usr/share/applications/com.tuxedocomputers.tcc.desktop || die "could not fix desktop Categories"
}

src_install() {
	insinto /
	doins -r etc opt usr

	find opt -type f -perm -a=x | while read -r f; do
		fperms 0755 "/${f}"
	done
	fperms 4755 /opt/tuxedo-control-center/chrome-sandbox

	dosym ../../opt/tuxedo-control-center/tuxedo-control-center /usr/bin/tuxedo-control-center

	systemd_dounit opt/tuxedo-control-center/resources/dist/tuxedo-control-center/data/dist-data/tccd.service
	systemd_dounit opt/tuxedo-control-center/resources/dist/tuxedo-control-center/data/dist-data/tccd-sleep.service

	newinitd "${FILESDIR}/tccd.initd" tccd
}

pkg_config() {
	ebegin "Reloading systemd"
	systemctl daemon-reload
	eend $?
	ebegin "Enabling and starting tccd.service"
	systemctl enable --now tccd
	eend $?
	ebegin "Enabling and starting tccd-sleep.service"
	systemctl enable --now tccd-sleep
	eend $?
}

pkg_postinst() {
	xdg_desktop_database_update
	xdg_icon_cache_update
	udev_reload
	elog
	elog "You need to enable tccd and tccd-sleep service before running tuxedo-control-center"
	elog
	elog "For your convenience, if you use systemd, you may just call:"
	elog "  emerge --config =app-laptop/${PF}"
	elog
}

pkg_postrm() {
	xdg_desktop_database_update
	xdg_icon_cache_update
	udev_reload
}
