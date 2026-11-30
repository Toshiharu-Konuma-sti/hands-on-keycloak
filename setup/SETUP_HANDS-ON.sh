#!/bin/sh
set -e

clear
S_TIME=$(date +%s)
CUR_DIR=$(cd $(dirname $0); pwd)
. ${CUR_DIR}/common.sh

start_banner

check_required_commands "jq"

$CUR_DIR/step01-keep_admin_permanent.sh
$CUR_DIR/step02-create_realm.sh
$CUR_DIR/step03-create_client_scope.sh
$CUR_DIR/step04-assign_audience_to_client_scope.sh
$CUR_DIR/step05-create_client.sh
$CUR_DIR/step06-assign_client_scope_to_client.sh
$CUR_DIR/step07-create_group.sh
$CUR_DIR/step08-create_realm_role.sh
$CUR_DIR/step09-assign_realm_role_to_group.sh
$CUR_DIR/step10-create_user.sh
$CUR_DIR/step11-assign_user_to_group.sh

finish_banner ${S_TIME}
