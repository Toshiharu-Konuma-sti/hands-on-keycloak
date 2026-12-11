#!/bin/sh
set -e

CUR_DIR=$(cd $(dirname $0); pwd)
. ${CUR_DIR}/common.sh
. ${CUR_DIR}/custom.sh
. ${CUR_DIR}/keycloak_rest_api.sh
. ${CUR_DIR}/variables.sh
. ${CUR_DIR}/.env-keycloak

call_show_start_banner

echo "\n### START: Get Access Token ##########"
AC_TOKEN=$(call_fetch_master_access_token ${KC_HOSTNAME} ${KC_BOOTSTRAP_ADMIN_USERNAME} ${KC_BOOTSTRAP_ADMIN_PASSWORD})

echo "\n### START: Create realm rols ##########"
# 一般社員 < 課長 < 部長 の3段階
# 説明(description)は、管理コンソールのレルムロール一覧で用途が分かるよう設定する
call_create_realm_role ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "my-staff-role" \
	"一般社員のロール。自分の経費の参照・申請ができる"
call_create_realm_role ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "my-manager-role" \
	"課長のロール。一般社員の権限に加え、承認待ち・承認済みの一覧を参照できる(複合ロール)"
call_create_realm_role ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "my-director-role" \
	"部長のロール。課長の権限に加え、経費を承認できる(複合ロール)"

echo "\n### START: Get realm roles ##########"
JSON_ROL=$(call_get_realm_roles ${KC_HOSTNAME} $AC_TOKEN $MY_REALM)

# 上位のロールが下位のロールを含む(複合ロール)。部長のトークンには、課長と一般社員のロールも入る
echo "\n### START: Include a lower role in a higher role (composite role) ##########"
run_assign_composite_role ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_ROL" "my-manager-role" "my-staff-role"
run_assign_composite_role ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_ROL" "my-director-role" "my-manager-role"

call_show_finish_banner
