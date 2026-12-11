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

echo "\n### START: Get client scopes ##########"
JSON_SCP=$(call_get_client_scopes ${KC_HOSTNAME} $AC_TOKEN $MY_REALM)

echo "\n### START: Map an audience to a client scopes ##########"

# 経費精算API(Resource Server)宛てのトークンにする。audに`api-expense`が入る
run_assign_audience_to_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_SCP" "expenses:read" "api-expense"
run_assign_audience_to_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_SCP" "expenses:write" "api-expense"
run_assign_audience_to_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_SCP" "expenses:approve" "api-expense"

# CLI実演用API(Resource Server)宛てのトークンにする。audに`api-cli-lab`が入る
run_assign_audience_to_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_SCP" "cli-lab:read" "api-cli-lab"
run_assign_audience_to_client_scope ${KC_HOSTNAME} $AC_TOKEN $MY_REALM "$JSON_SCP" "cli-lab:write" "api-cli-lab"

call_show_finish_banner
