#!/bin/sh

CUR_DIR=$(cd $(dirname $0); pwd)
. $CUR_DIR/functions.sh
. $CUR_DIR/variables.sh
. $CUR_DIR/req_kc_apis.sh
. ${CUR_DIR}/.env-keycloak

call_show_start_banner

REDIRECT="http://localhost:8222/*"

echo "\n### START: Get Access Token ##########"
AC_TOKEN=$(call_fetch_master_access_token ${KC_URL} ${KC_BOOTSTRAP_ADMIN_USERNAME} ${KC_BOOTSTRAP_ADMIN_PASSWORD})

echo "\n### START: Create clients ##########"
call_create_client $KC_URL $AC_TOKEN $MY_REALM "my-api-gateway" "" false
call_create_client $KC_URL $AC_TOKEN $MY_REALM "expense-api" "" false
# 表示名は、Localization登録したキー(${...})を渡す。同意画面の表示は日英で切り替わる
# 経費申請アプリと経費承認アプリは、それぞれ専用のログインテーマ(container/keycloak/themes/)を使う
call_create_client $KC_URL $AC_TOKEN $MY_REALM "app-expense-claim" $REDIRECT true \
	'${client_app_expense_claim}' "expense-claim" "経費の申請者がログインするRPアプリ。同意画面あり、専用ログインテーマ(expense-claim)を使用"
call_create_client $KC_URL $AC_TOKEN $MY_REALM "app-expense-approval" $REDIRECT true \
	'${client_app_expense_approval}' "expense-approval" "経費の承認者がログインするRPアプリ。同意画面あり、専用ログインテーマ(expense-approval)を使用"
call_create_client $KC_URL $AC_TOKEN $MY_REALM "app-cli-lab" $REDIRECT false \
	'${client_app_cli_lab}' "" "curlで認可コードフローを実演するCLIハンズオン用クライアント。同意画面なし"

echo "\n### START: Get clients ##########"
call_get_clients $KC_URL $AC_TOKEN $MY_REALM

call_show_finish_banner
