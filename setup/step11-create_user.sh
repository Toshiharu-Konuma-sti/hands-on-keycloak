#!/bin/sh

CUR_DIR=$(cd $(dirname $0); pwd)
. $CUR_DIR/functions.sh
. $CUR_DIR/variables.sh
. $CUR_DIR/req_kc_apis.sh
. ${CUR_DIR}/.env-keycloak

call_show_start_banner

echo "\n### START: Get Access Token ##########"
AC_TOKEN=$(call_fetch_master_access_token ${KC_URL} ${KC_BOOTSTRAP_ADMIN_USERNAME} ${KC_BOOTSTRAP_ADMIN_PASSWORD})

echo "\n### START: Create users ##########"
##	call_enter_message "password of user to create"
##	PASSWD=$(call_enter_capture)
USER_NM="boss.sios"
PASSWD=$USER_NM
call_create_user $KC_URL $AC_TOKEN $MY_REALM $USER_NM $PASSWD
USER_NM="staff.sios"
PASSWD=$USER_NM
call_create_user $KC_URL $AC_TOKEN $MY_REALM $USER_NM $PASSWD
USER_NM="taro.sios"
PASSWD=$USER_NM
call_create_user $KC_URL $AC_TOKEN $MY_REALM $USER_NM $PASSWD
# 多要素認証(TOTP)を体験する専用のユーザ。他のユーザ(CLIで使うtaro.sios等)に影響が出ないよう分けている。
# 必須アクション(CONFIGURE_TOTP)により、最初のログインでTOTPの登録を求められ、登録後はログインのたびにワンタイムパスワードを求められる
USER_NM="otp.sios"
PASSWD=$USER_NM
call_create_user $KC_URL $AC_TOKEN $MY_REALM $USER_NM $PASSWD "CONFIGURE_TOTP"

echo "\n### START: Get users ##########"
call_get_users $KC_URL $AC_TOKEN $MY_REALM

call_show_finish_banner
