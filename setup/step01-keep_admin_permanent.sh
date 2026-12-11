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

# ローカル検証用に、bootstrap adminを一時ユーザー扱いにしない(管理画面の警告を消す)。
# is_temporary_adminはunmanaged attributeのため、編集中だけmasterレルムのポリシーを緩める。
echo "\n### START: Allow editing unmanaged attributes in master ##########"
call_set_unmanaged_attribute_policy ${KC_HOSTNAME} $AC_TOKEN "master" "ADMIN_EDIT"

echo "\n### START: Remove is_temporary_admin from the bootstrap admin ##########"
call_remove_temporary_admin_flag ${KC_HOSTNAME} $AC_TOKEN "master" ${KC_BOOTSTRAP_ADMIN_USERNAME}

echo "\n### START: Restore the unmanaged attribute policy in master ##########"
call_set_unmanaged_attribute_policy ${KC_HOSTNAME} $AC_TOKEN "master" ""

call_show_finish_banner
