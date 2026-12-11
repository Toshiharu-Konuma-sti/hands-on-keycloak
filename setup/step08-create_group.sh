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

echo "\n### START: Create groups ##########"
call_create_group ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "my-staff-grp"
call_create_group ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "my-manager-grp"
call_create_group ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "my-director-grp"

echo "\n### START: Get groups ##########"
JSON_GRP=$(call_get_groups ${KC_HOSTNAME} $AC_TOKEN $MY_REALM)

# 新規ユーザ(自己登録、管理者作成、Google等のIDフェデレーション)を、最初は一般社員(my-staff-grp)にする。
# 昇格は、管理者がmy-manager-grp等へ参加させて行う。
echo "\n### START: Set a default group for new users ##########"
GRP_ID=$(call_extract_id_from_json "$JSON_GRP" "name" "my-staff-grp")
call_add_default_group ${KC_HOSTNAME} $AC_TOKEN $MY_REALM $GRP_ID

echo "\n### START: Get default groups ##########"
call_get_default_groups ${KC_HOSTNAME} $AC_TOKEN $MY_REALM

call_show_finish_banner
