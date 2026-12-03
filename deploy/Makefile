# SPDX-FileCopyrightText: 2026 coRAN LABS Private Limited
# SPDX-FileCopyrightText: 2026 TOSSI Foundation
# SPDX-License-Identifier: Apache-2.0
#
# TOSSI Core. Run from this folder; every setting is in vars/core.yml.
#   make install   install the whole core (run again after changing vars/core.yml)
#   make status    check that every part is up
#   make remove    remove everything the install made

export PATH := $(PATH):$(HOME)/.local/bin
PLAY := ansible-playbook core.yml

.PHONY: help install status remove

help:
	@sed -n '4,7p' Makefile | sed 's/^# \{0,1\}//'

install:
	$(PLAY) --tags install

status:
	$(PLAY) --tags verify

remove:
	$(PLAY) --tags remove
