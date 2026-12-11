#!/bin/sh
set -e

CUR_DIR=$(cd $(dirname $0); pwd)
. ${CUR_DIR}/common.sh
. ${CUR_DIR}/custom.sh
. ${CUR_DIR}/keycloak_rest_api.sh
. ${CUR_DIR}/variables.sh
. ${CUR_DIR}/.env-keycloak

call_show_start_banner

echo "\n### START: Get an access token ##########"
AC_TOKEN=$(call_fetch_master_access_token ${KC_HOSTNAME} ${KC_BOOTSTRAP_ADMIN_USERNAME} ${KC_BOOTSTRAP_ADMIN_PASSWORD})

echo "\n### START: Get groups ##########"
JSON_GRP=$(call_get_groups ${KC_HOSTNAME} $AC_TOKEN $MY_REALM)

echo "\n### START: Get realm roles ##########"
JSON_ROL=$(call_get_realm_roles ${KC_HOSTNAME} $AC_TOKEN $MY_REALM)

echo "\n### START: Assign a realm rols to a group ##########"
run_assign_realm_role_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_ROL" "my-staff-grp" "my-staff-role"
run_assign_realm_role_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_ROL" "my-manager-grp" "my-manager-role"
run_assign_realm_role_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_ROL" "my-director-grp" "my-director-role"

call_show_finish_banner
