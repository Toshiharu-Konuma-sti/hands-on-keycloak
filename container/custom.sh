
# {{{ create_container()
# $1: the current directory
create_container()
{
	CUR_DIR=$1
	echo "\n### START: Create new containers ##########"
	# RP/RSのビルドで使うGradleキャッシュ。`down -v`で消えないよう、composeの外で作る(既にあれば何もしない)
	docker volume create hands-gradle-cache-rs > /dev/null
	docker volume create hands-gradle-cache-rp > /dev/null
	docker compose \
		-f $CUR_DIR/docker-compose.yml \
		up -d -V --remove-orphans
}
# }}}

# {{{ destory_container()
# $1: the current directory
destory_container()
{
	CUR_DIR=$1
	echo "\n### START: Destory existing containers ##########"
	docker compose \
		-f $CUR_DIR/docker-compose.yml \
		down -v --remove-orphans
}
# }}}

# {{{ rebuild_container()
# $1: the current directory
# $2: the name of container to rebuild
rebuild_container()
{
	CUR_DIR=$1
	CONTAINER_NM=$2
	echo "\n### START: Rebuild a container ##########"
	docker stop $CONTAINER_NM
	IMAGE_NM=$(docker inspect --format='{{.Config.Image}}' $CONTAINER_NM)
	docker rm $CONTAINER_NM
	docker rmi $IMAGE_NM
	docker compose \
		-f $CUR_DIR/docker-compose.yml \
		up -d -V --build $CONTAINER_NM
}
# }}}

# {{{ show_url()
show_url()
{
	cat << EOS

/************************************************************
 * Information:
 * - Navigate to Web ui tools with the URL below.
 *   - Keycloak:        http://localhost:8080
 *   - Nextcloud:       http://localhost:8081
 *   - Grafana:         http://localhost:3000
 *   - Relying Party:   http://localhost:8222
 *   - Resource Server: http://localhost:8111/apis/whoami (needs an access token)
 *   - Maildev:         http://localhost:1080 (mails sent by Keycloak)
 *   - Google Cloud:    https://console.cloud.google.com
 ***********************************************************/

EOS
}
# }}}

# {{{ show_usage()
show_usage()
{
	cat << EOS
Usage: $(basename $0) [options]

Start the containers needed for the hands-on. If there are any containers
already running, stop them and remove resources beforehand.

Options:
  up                    Start the containers.
  down                  Stop the containers and remove resources.
  rebuild {container}   Stop the specified container, removes its image, and
                        restarts it.
  list                  Show the list of containers.
  info                  Show the information such as URLs.

EOS
}
# }}}


# {{{ run_assign_audience_to_client_scope()
# $1: Admin REST API Host
# $2: access token
# $3: realm
# $4: json of client scope
# $5: client scope's name to map an audience
# $6: client's name as an audience
run_assign_audience_to_client_scope()
{
	SCP_NM=$5
	SCP_ID=$(call_extract_id_from_json "$4" "name" $SCP_NM)
	CLT_NM=$6
	call_assign_audience_to_client_scope $1 $2 $3 $SCP_ID $CLT_NM
	call_get_client_scope_audience $1 $2 $3 $SCP_ID
}
# }}}

# {{{ run_assign_def_client_scope_to_client()
# $1: Admin REST API Host
# $2: access token
# $3: realm
# $4: json of client
# $5: json of client scope
# $6: client's name
# $7: client scope's name
run_assign_def_client_scope_to_client()
{
	CLT_NM=$6
	CLT_ID=$(call_extract_id_from_json "$4" "clientId" $CLT_NM)
	SCP_NM=$7
	SCP_ID=$(call_extract_id_from_json "$5" "name" $SCP_NM)
	call_assign_def_client_scope_to_client $1 $2 $3 $CLT_ID $SCP_ID
	call_get_def_client_scopes_in_client $1 $2 $3 $CLT_ID
}
# }}}

# {{{ run_assign_opt_client_scope_to_client()
# $1: Admin REST API Host
# $2: access token
# $3: realm
# $4: json of client
# $5: json of client scope
# $6: client's name
# $7: client scope's name
run_assign_opt_client_scope_to_client()
{
	CLT_NM=$6
	CLT_ID=$(call_extract_id_from_json "$4" "clientId" $CLT_NM)
	SCP_NM=$7
	SCP_ID=$(call_extract_id_from_json "$5" "name" $SCP_NM)
	call_assign_opt_client_scope_to_client $1 $2 $3 $CLT_ID $SCP_ID
	call_get_opt_client_scopes_in_client $1 $2 $3 $CLT_ID
}
# }}}

# {{{ run_assign_composite_role()
# $1: Admin REST API Host
# $2: access token
# $3: realm
# $4: json of roles
# $5: the higher role's name (it will include the lower role)
# $6: the lower role's name to include
run_assign_composite_role()
{
	HIGH_ID=$(call_extract_id_from_json "$4" "name" $5)
	LOW_ID=$(call_extract_id_from_json "$4" "name" $6)
	call_assign_composite_role_to_role $1 $2 $3 $HIGH_ID $LOW_ID $6
}
# }}}

# {{{ run_assign_realm_role_to_group()
# $1: Admin REST API Host
# $2: access token
# $3: realm
# $4: json of groups
# $5: json of roles
# $6: group's name
# $7: role's name
run_assign_realm_role_to_group()
{
	GRP_NM=$6
	GRP_ID=$(call_extract_id_from_json "$4" "name" $GRP_NM)
	ROL_NM=$7
	ROL_ID=$(call_extract_id_from_json "$5" "name" $ROL_NM)
	call_assign_realm_role_to_group $1 $2 $3 $GRP_ID $ROL_ID $ROL_NM
	call_get_realm_roles_in_group $1 $2 $3 $GRP_ID
}
# }}}

# {{{ run_assign_user_to_group()
# $1: Admin REST API Host
# $1: access token
# $2: realm
# $3: json of groups
# $4: json of users
run_assign_user_to_group()
{
	GRP_NM=$6
	GRP_ID=$(call_extract_id_from_json "$4" "name" $GRP_NM)
	USR_NM=$7
	USR_ID=$(call_extract_id_from_json "$5" "username" $USR_NM)
	call_assign_user_to_group $1 $2 $3 $USR_ID $GRP_ID
	call_get_members_in_group $1 $2 $3 $GRP_ID
}
# }}}
