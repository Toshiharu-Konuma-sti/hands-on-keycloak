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

echo "\n### START: Get users ##########"
JSON_USR=$(call_get_users ${KC_HOSTNAME} $AC_TOKEN $MY_REALM)

echo "\n### START: Assign a user to a group ##########"
run_assign_user_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_USR" "my-staff-grp" "staff.sios"
run_assign_user_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_USR" "my-manager-grp" "taro.sios"
run_assign_user_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_USR" "my-director-grp" "boss.sios"
run_assign_user_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_USR" "my-staff-grp" "otp.sios"
run_assign_user_to_group \
	${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_GRP" "$JSON_USR" "my-staff-grp" "passkey.sios"

call_show_finish_banner
