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

echo "\n### START: Create client scopes ##########"
# 同意画面の文言は、Localization登録したキー(${...})を渡す。表示は日英で切り替わる
# 説明(description)は、管理コンソールのクライアントスコープ一覧で用途が分かるよう設定する

call_create_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "expenses:read" '${scope_expenses_read}' \
	"経費の参照スコープ。経費精算API(api-expense)宛てのaudを加える"
call_create_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "expenses:write" '${scope_expenses_write}' \
	"経費の申請スコープ。経費精算API(api-expense)宛てのaudを加える"
call_create_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "expenses:approve" '${scope_expenses_approve}' \
	"経費の承認スコープ。経費精算API(api-expense)宛てのaudを加える"

call_create_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "cli-lab:read" "" \
	"CLIハンズオン用の参照スコープ。CLI実演用API(api-cli-lab)宛てのaudを加える"
call_create_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "cli-lab:write" "" \
	"CLIハンズオン用の更新スコープ。CLI実演用API(api-cli-lab)宛てのaudを加える"

echo "\n### START: Get client scopes ##########"
call_get_client_scopes ${KC_HOSTNAME} $AC_TOKEN $MY_REALM

call_show_finish_banner
