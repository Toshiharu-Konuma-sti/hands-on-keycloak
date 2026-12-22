#!/bin/sh
set -e

CUR_DIR=$(cd $(dirname $0); pwd)
. ${CUR_DIR}/common.sh
. ${CUR_DIR}/keycloak_rest_api.sh
. ${CUR_DIR}/variables.sh
. ${CUR_DIR}/.env-keycloak

call_show_start_banner

echo "\n### START: Get Access Token ##########"
AC_TOKEN=$(call_fetch_master_access_token ${KC_HOSTNAME} ${KC_BOOTSTRAP_ADMIN_USERNAME} ${KC_BOOTSTRAP_ADMIN_PASSWORD})

echo "\n### START: Create users ##########"
##	call_enter_message "password of user to create"
##	PASSWD=$(call_enter_capture)
USER_NM="staff.sios"
PASSWD=$USER_NM
call_create_user ${KC_HOSTNAME} $AC_TOKEN $MY_REALM $USER_NM $PASSWD
USER_NM="taro.sios"
PASSWD=$USER_NM
call_create_user ${KC_HOSTNAME} $AC_TOKEN $MY_REALM $USER_NM $PASSWD
USER_NM="boss.sios"
PASSWD=$USER_NM
call_create_user ${KC_HOSTNAME} $AC_TOKEN $MY_REALM $USER_NM $PASSWD
USER_NM="otp.sios"
PASSWD=$USER_NM
call_create_user ${KC_HOSTNAME} $AC_TOKEN $MY_REALM $USER_NM $PASSWD "CONFIGURE_TOTP"
USER_NM="passkey.sios"
PASSWD=$USER_NM
call_create_user ${KC_HOSTNAME} $AC_TOKEN $MY_REALM $USER_NM $PASSWD "webauthn-register-passwordless"

echo "\n### START: Get users ##########"
call_get_users ${KC_HOSTNAME} $AC_TOKEN $MY_REALM

call_show_finish_banner
