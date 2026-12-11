#!/bin/sh
set -e

CUR_DIR=$(cd $(dirname $0); pwd)
. ${CUR_DIR}/common.sh
. ${CUR_DIR}/keycloak_rest_api.sh
. ${CUR_DIR}/variables.sh
. ${CUR_DIR}/.env-keycloak

call_show_start_banner

REDIRECT="http://localhost:8222/*"

echo "\n### START: Get Access Token ##########"
AC_TOKEN=$(call_fetch_master_access_token ${KC_HOSTNAME} ${KC_BOOTSTRAP_ADMIN_USERNAME} ${KC_BOOTSTRAP_ADMIN_PASSWORD})

echo "\n### START: Create clients for RP application ##########"
call_create_client ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "app-expense-claim" $REDIRECT false true \
	'${client_app_expense_claim}' \
	"経費の申請者がログインするRPアプリ。同意画面あり、専用ログインテーマ(expense-claim)を使用" \
	"expense-claim"
call_create_client ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "app-expense-approval" $REDIRECT false true \
	'${client_app_expense_approval}' \
	"経費の承認者がログインするRPアプリ。同意画面あり、専用ログインテーマ(expense-approval)を使用" \
	"expense-approval"

echo "\n### START: Create clients for CLI ##########"
call_create_client ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "app-cli-lab" $REDIRECT true false \
	'${client_app_cli_lab}' \
	"curlで認可コードフローとクライアントクレデンシャルフローを実演するCLIハンズオン用クライアント。同意画面なし"

echo "\n### START: Create clients for Audience Mapper ##########"
call_create_client ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "api-expense" "" false false \
	'${client_api_expense}' \
	"経費精算API(Resource Server)の宛先(aud)を表すクライアント。ログインには使わず、スコープのAudienceマッパーが参照する"
call_create_client ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "api-cli-lab" "" false false \
	'${client_api_cli_lab}' \
	"CLIハンズオン用API(Resource Server)の宛先(aud)を表すクライアント。経費APIとは別の宛先。ログインには使わず、スコープのAudienceマッパーが参照する"

echo "\n### START: Get clients ##########"
call_get_clients ${KC_HOSTNAME} $AC_TOKEN $MY_REALM

call_show_finish_banner
