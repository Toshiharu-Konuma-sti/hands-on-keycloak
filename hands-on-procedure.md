
# 簡易手順メモ

## 目次

- [Keycloak の演習](#keycloak-の演習)
    - [前提(事前準備)](#前提事前準備)
    - [SAMLとOIDCの使い分け](#samlとoidcの使い分け)
        - [SAMLでのスコープ・ロールによる制御](#samlでのスコープロールによる制御)
    - [NextcloudでSAML連携構築](#nextcloudでsaml連携構築)
        - [1. KeycloakにSAMLクライアントを作成する](#1-keycloakにsamlクライアントを作成する)
        - [2. NextcloudにSAMLの設定をする](#2-nextcloudにsamlの設定をする)
        - [3. 動作確認](#3-動作確認)
        - [4. (発展)部長のグループに管理設定を委任する](#4-発展部長のグループに管理設定を委任する)
        - [5. (発展)確認ポイント](#5-発展確認ポイント)
        - [トラブルシュート](#トラブルシュート)
    - [GrafanaでOIDC連携構築](#grafanaでoidc連携構築)
        - [1. KeycloakにOIDCクライアントを作成する](#1-keycloakにoidcクライアントを作成する)
        - [2. GrafanaにOIDCの設定をする](#2-grafanaにoidcの設定をする)
        - [3. 動作確認](#3-動作確認-1)
        - [4. KeycloakのロールをGrafanaのロールにマッピングする](#4-keycloakのロールをgrafanaのロールにマッピングする)
        - [5. (発展)確認ポイント](#5-発展確認ポイント-1)
        - [トラブルシュート](#トラブルシュート-1)
    - [独自実装した RP と RS で OAuth 連携確認](#独自実装した-rp-と-rs-で-oauth-連携確認)
        - [前提](#前提)
        - [スコープとロール](#スコープとロール)
        - [体験1: ログインして、トークンの中身を見る](#体験1-ログインしてトークンの中身を見る)
        - [体験2: 一覧を見て、申請してみる(スコープ)](#体験2-一覧を見て申請してみるスコープ)
        - [体験3: スコープを増やして、申請する](#体験3-スコープを増やして申請する)
        - [体験4: 課長と部長で、承認待ちの一覧と承認を試す(スコープとロール)](#体験4-課長と部長で承認待ちの一覧と承認を試すスコープとロール)
        - [体験5: アプリの違いを見る(Keycloakがスコープを決める)](#体験5-アプリの違いを見るkeycloakがスコープを決める)
        - [まとめ(期待される結果)](#まとめ期待される結果)
        - [興味のある人向け: 仕組みを読む](#興味のある人向け-仕組みを読む)
        - [トラブルシュート](#トラブルシュート-2)
    - [GoogleアカウントでID連携(フェデレーション)構築](#googleアカウントでid連携フェデレーション構築)
        - [1. GoogleでOAuthクライアントを作成する](#1-googleでoauthクライアントを作成する)
        - [2. KeycloakにGoogleを登録する](#2-keycloakにgoogleを登録する)
        - [3. 動作確認](#3-動作確認-2)
        - [4. (発展)連携したユーザを、一般社員から課長に昇進させる](#4-発展連携したユーザを一般社員から課長に昇進させる)
        - [5. (発展)確認ポイント](#5-発展確認ポイント-2)
        - [トラブルシュート](#トラブルシュート-3)


## Keycloak の演習

### 前提(事前準備)

- コンテナが起動していること。
    $ cd container && ./CREATE_CONTAINER.sh
- Keycloakに`handson`レルムとユーザ等が作成済みであること。
    $ cd setup && ./SETUP_HANDS-ON.sh
- 各サービスのURLと認証情報。

    | サービス  | URL                    | ユーザ / パスワード                     |
    |-----------|------------------------|-----------------------------------------|
    | Keycloak  | http://localhost:8080/ | admin / password (masterレルム管理者)   |
    | Nextcloud | http://localhost:8081/ | admin / password (ローカル管理者)       |
    | Grafana   | http://localhost:3000/ | admin / password (ローカル管理者)       |
    | Maildev   | http://localhost:1080/ | 認証なし (Keycloakが送信したメールを宛先問わず受信) |

- `handson`レルムは「Verify email」が有効で、SMTPはMaildevに向けてある。(Admin Consoleの[Realm settings] > [Login] / [Email]タブ)
  自己登録したユーザには確認メールが送信されるので、Maildevで開いてリンクをクリックする。
  初期ユーザ(下記4名)はメール確認済みで作成される。

- 連携後にログインするKeycloakのユーザ(`handson`レルム)。

    | ユーザ      | パスワード  | 役職   | 付与されるレルムロール                                          |
    |-------------|-------------|--------|-----------------------------------------------------------------|
    | staff.sios  | staff.sios  | 一般社員 | my-staff-role                                                   |
    | taro.sios   | taro.sios   | 課長   | my-manager-role (my-staff-roleを含む)                           |
    | boss.sios   | boss.sios   | 部長   | my-director-role (my-manager-roleとmy-staff-roleを含む)             |
    | otp.sios    | otp.sios    | 一般社員 | my-staff-role (多要素認証(TOTP)を体験する専用。最初のログインでTOTPの登録を求められる) |

    上位のロールは下位のロールを含む(複合ロール)。トークンには、含まれるロールもすべて展開されて入る。

    新規に作られるユーザ(ログイン画面からの自己登録、Google等のIDフェデレーション)は、最初は一般社員(`my-staff-grp`)になる。(デフォルトグループ)

- ブラウザからのアクセスは`localhost`、コンテナ間(サーバ間)の通信はコンテナ名(`keycloak`)を使う点に注意する。


### SAMLとOIDCの使い分け

どちらも、利用者から見れば「Keycloakでログインして、アプリに入る」という同じ結果になる。
違いは、接続するアプリの対応状況や、将来の使い方で決まる。

| 観点                 | SAML 2.0                                   | OIDC (OAuth 2.0)                                   |
|----------------------|--------------------------------------------|----------------------------------------------------|
| 主な領域             | 企業向けSaaS・業務システムのシングルサインオン | Web・モバイル・SPA・APIの認証                      |
| データの形式         | XML(署名付き)                              | JSON / JWT                                         |
| 設定の手間           | 多い(メタデータ、証明書、属性のマッピング) | 少ない(クライアントID・シークレット・リダイレクトURI) |
| スマホアプリ・SPA    | 不向き(ブラウザのリダイレクトが前提)       | 向いている(PKCE)                                 |
| APIの保護(認可)    | 想定していない(認証が目的)                 | アクセストークンで、標準的に扱える                 |
| 連携先に渡す情報の制御 | IdP側のマッパーで出力する属性(Attribute)を固定する。スコープのような動的な要求は無い | スコープ/クレームで、クライアントが要求・制御できる |
| ロール・グループの連携 | 属性として渡す(`Role list`/`Group list`マッパー)。解釈と権限への反映はアプリ(SP)次第 | クレームとして渡す(`realm_access.roles`等)。解釈はアプリ(RP/RS)次第 |
| 対応しているアプリ   | 古い企業向け製品、一部のSaaSに多い           | 新しい製品、クラウドネイティブなアプリに多い       |

選び方の目安:

1. アプリが片方にしか対応していない場合は、その方式にする。実務で最も多い決め方で、この演習のNextcloud(SAML)とGrafana(OIDC)も、各アプリの対応状況に合わせている。
2. 両方に対応している場合は、特別な理由がなければOIDCにする。設定が簡単で、仕様も新しく、調べやすい。
3. APIやモバイルアプリ、SPAを扱う場合は、OIDC(OAuth 2.0)が前提になる。「独自実装した RP と RS で OAuth 連携確認」の体験(スコープとロール)は、アクセストークンで権限を制御するOAuth 2.0の仕組みで、SAMLではなくOIDC(OAuth 2.0)側の考え方になる。
4. 稼働中のSAML連携がある、取引先や外部のSaaSがSAMLを要求している場合は、SAMLを使い続ける。

Keycloakは、1つのレルムにSAMLとOIDCのクライアントを混在させられる。
ユーザ・グループ・ロールは共通で管理できるため、アプリごとに、対応するプロトコルを選べる。

#### SAMLでのスコープ・ロールによる制御

OIDCのスコープやロールに相当することは、SAMLでも、属性(Attribute)として実現できる。ただし、考え方が異なる。

| OIDC                           | SAML                                                           |
|--------------------------------|----------------------------------------------------------------|
| クレーム                       | Attribute(Assertionの`AttributeStatement`)                     |
| ロール(`realm_access.roles`等) | Attributeとして出力する(Keycloakの`Role list`マッパー)         |
| グループ                       | Attributeとして出力する(Keycloakの`Group list`マッパー)        |
| スコープ(`scope=profile email`) | 概念が無い                                                     |
| アクセストークンによるAPI認可  | 想定外(ブラウザのSSOが対象)                                    |

- スコープが無いため、連携先が「何を受け取るか」を要求することはできない。IdP側で、クライアントごとに出力する属性をマッパーで固定する。
  KeycloakではSAMLクライアントにもClient scopesがあり、属性の出力セットとして使えるが、リクエストごとに変えることはできない。
- IdPの役割は、ロールやグループを属性として渡すところまで。渡された属性を権限にどう反映するかは、連携先(SP)の機能による。
  Nextcloudでは、`user_saml`の[属性マッピング]にある「グループにマップする属性」で、SAML属性をNextcloudのグループに対応づけられる。(「NextcloudでSAML連携構築」の手順2で、実際に設定する)
- ログイン自体をIdP側で制限することもできる(特定のロールを持つユーザだけに許可する等)が、OIDCほど手軽ではない。実務では「属性を渡し、SP側で制御する」形が主流。
- 手順1-8で外した`role_list`は、ロールごとに同名の`Role`属性を複数出力する標準の仕組み。Nextcloudではエラーになるため、ロールは、別のマッパーで別名(例: `groups`)の1つの属性にまとめて渡す。(手順1-10)


### NextcloudでSAML連携構築

Keycloakが IdP(Identity Provider)、Nextcloudが SP(Service Provider) になる。
Nextcloudはコンテナ初回起動時に自動インストールされ、`user_saml`アプリ(8.5.0)も導入済み。

#### 1. KeycloakにSAMLクライアントを作成する

1. http://localhost:8080/admin/ に`admin / password`でログインし、`handson`レルムを選択する。
2. [Clients] > [Create client] を押し、以下を入力して[Next]。
    - Client type : SAML
    - Client ID   : nextcloud
      (NextcloudのSP Entity ID。手順2-6でNextcloud側にも同じ値を入力し、完全一致させる必要がある)
    - Name        : nextcloud
3. 以下を入力して[Save]。
    - Root URL            : http://localhost:8081/
    - Valid redirect URIs : http://localhost:8081/apps/user_saml/saml/acs  (NextcloudのACS URL)
4. [Settings]タブで以下を設定して[Save]。
    - [SAML capabilities]セクション
        - Name ID format       : username
        - Force name ID format : On
    - [Signature and Encryption]セクション
        - Sign documents       : On (既定)
    - [Logout settings]セクション
        - Front channel logout : On (既定)
5. [Keys]タブで以下を設定。
    - Client signature required: Off（表示される確認画面でYESを選択。Nextcloudは既定でSAMLリクエストに署名しないため）
6. [Advanced]タブで以下を設定。
    - [Fine Grain SAML Endpoint Configuration]セクションで以下を設定して[Save]。
        - Logout Service Redirect Binding URL : http://localhost:8081/apps/user_saml/saml/sls
   (Nextcloudのシングルログアウト(SLO)用URL。未設定だとNextcloudのログアウト時に
    Keycloakで`ログアウトに失敗しました`と表示される)
7. [Client scopes]タブ > `<Client ID>-dedicated` > [Configure a new mapper]ボタン > [User Property] で、以下のマッパーを作成する。（1つ作成後は[Configure a new mapper]ボタンではなく、[Add mapper] > [By configuration]を選択）

    | Name     | Property  | SAML Attribute Name | SAML Attribute NameFormat |
    |----------|-----------|---------------------|---------------------------|
    | username | username  | username            | Basic                     |
    | email    | email     | email               | Basic                     |
    | name     | firstName | displayName         | Basic                     |

8. [Client scopes]タブで`role_list`を選択して[Remove]する。
   (`role_list`は既定で、ロールごとに同名(`Role`)のAttributeを複数出力する。
    Nextcloudのsaml処理は同名のAttributeを許さずエラーになるため。ロールは、手順10で別のマッパーを使って渡す)
9. [Client scopes]タブ > `<Client ID>-dedicated` > [Scope]タブを開き、`Full scope allowed`を Off にする。
   [Assign role]を押して、レルムロールの`my-director-role`を選んで[Assign]する。
   (Nextcloudに渡すロールを絞る。Onのままだと、`default-roles-handson`や`offline_access`等の無関係なロールも、すべてNextcloudのグループになる。
    `my-director-role`は複合ロールのため、含まれる`my-manager-role`と`my-staff-role`も対象になる)
10. [Client scopes]タブ > `<Client ID>-dedicated` > [Mappers]タブ > [Add mapper] > [By configuration] > `Role list` で、以下を入力して[Save]。
    - Name                     : groups
    - Role attribute name      : groups
    - SAML Attribute NameFormat: Basic
    - Single Role Attribute    : On (既定)
   (手順8で外した`role_list`の代わりに、ロールを`groups`という1つのAttributeにまとめて出力する。
    OIDCがロールを最初からトークンに含めるのと同様に、ここで最初からグループとして渡す。Onにすると、複数のロールが1つのAttributeにまとまる)

#### 2. NextcloudにSAMLの設定をする

1. http://localhost:8081/ に`admin / password`でログインする。
2. 右上のアイコン > [アプリ] > [アクティブなアプリ] に`SSO & SAML authentication`(user_saml)があることを確認する。
   - 無い場合は、以下で導入する。(または[アプリ]の検索から有効化する)
       $ docker exec -u www-data nextcloud php occ app:install user_saml
3. http://localhost:8080/realms/handson/protocol/saml/descriptor をブラウザで開き、以下の値を確認する。
    - `EntityDescriptor`の`entityID`                  : http://localhost:8080/realms/handson
    - `SingleSignOnService`(`HTTP-POST`)の`Location`  : http://localhost:8080/realms/handson/protocol/saml
    - `<ds:X509Certificate>`の値                      : 署名検証用の証明書
   ※メタデータURLからの自動取得は使わず、手入力する。
     Nextcloudコンテナからは`localhost:8080`に届かず、`keycloak:8080`で取得すると
     ブラウザから到達できないURLが設定に入ってしまうため。
4. Nextcloudの右上のアイコン > [管理者設定] > 左メニュー[SSOとSAML認証]を開く。
   [組み込みのSAML認証を使用する]/[環境変数を使用する]の2つのボタンが表示されるので、[組み込みのSAML認証を使用する]を押す。
   パスワードを求められたらログインパスワードを入力する。
   (UIが英語の場合は`Use built-in SAML authentication`)
5. [グローバル設定]で`複数のユーザーのバックエンド（LDAPなど）の使用を許可する`にチェックを入れる。
   (外すとローカル管理者でログインできなくなるため、必ず入れる)
6. [登録済みのプロバイダー]の[＋（プロバイダーの新規登録）]を押し、作成された`プロバイダー 1`の設定画面を開く。
   以下を設定する。(画面の見出しは[一般]/[Service Providerデータ]/[Identity Providerデータ]/[属性マッピング]/[セキュリティ設定])
    - [一般]
        - UIDをマップする属性              : username
          (「属性マッピング」ではなく、[一般]にある。必須項目)
    - [Service Providerデータ]
        - サービスプロバイダエンティティID(オプション) : nextcloud (手順1-2のClient IDと同じ値。空欄のままだと既定値のURLになり、Keycloakと一致しなくなる)
    - [Identity Providerデータ]
        - IdPエンティティの識別子(URIでなければならない) : http://localhost:8080/realms/handson
        - SPが認証要求メッセージを送信するIdPのURLターゲット
                                           : http://localhost:8080/realms/handson/protocol/saml
        - URL SPがSLO要求を送信するIdPの場所 : http://localhost:8080/realms/handson/protocol/saml
        - IdPの公開X.509証明書             : 手順2-3の`X509Certificate`の値
          (Keycloak管理画面 > Realm settings > Keys > RS256 の[Certificate]でも取得できる)
    - [属性マッピング]
        - 表示名をにマップする属性         : displayName
        - 電子メールアドレスをマップする属性 : email
        - ユーザーグループをマップする属性   : groups
          (手順1-10で出力した`groups`属性。値がNextcloudのグループになりKeycloakのロールと連携する。グループ名には既定の接頭辞`SAML_`が付く。例: `my-director-role`なら`SAML_my-director-role`)
        - (クォータ/ホーム/MFA/LDAP/グループマッピング接頭辞は空欄のまま。接頭辞を空にすると既定の`SAML_`が使われる)
    - [セキュリティ設定]は既定のままにする。
7. [変更を保存]を押す。
8. 設定画面に`有効なメタデータ`と表示されることを確認する。(`メタデータが無効です`の場合は入力値を見直す)
   また、登録済みのプロバイダー一覧から `プロバイダー 1`を選択したポップアップ画面で[メタデータXMLをダウンロード]から取得できるSPメタデータが、手順1で登録したEntity ID(Client ID)/ACS URLになっていることを確認する。
   (http://localhost:8081/apps/user_saml/saml/metadata でも確認できる。保存前は`SAML provider #1 does not exist or has not been configured yet.`のエラーになる)

#### 3. 動作確認

1. Nextcloudからログアウトし(またはシークレットウィンドウで) http://localhost:8081/ を開く。
2. ログイン画面の[SSO & SAML log in]を押す。
3. Keycloakのログイン画面に遷移することを確認し、`boss.sios / boss.sios`でログインする。（ログインするユーザーの初回アクセス時には、NextCloud側の準備があるためリダイレクト時間が少々掛かる）
4. Nextcloudにログインでき、右上のユーザが`boss.sios`になっていることを確認する。
5. 他のユーザ(`staff.sios`、`taro.sios`)でも同様にログインできることを確認する。(グループは、ログインのたびにロールから反映される)
6. ローカル管理者でログインし直し、[ユーザー]一覧に各ユーザが自動作成され、グループが以下になっていることを確認する。

    | ユーザ     | 所属するグループ                                 |
    |------------|--------------------------------------------------|
    | boss.sios  | my-director-role、my-manager-role、my-staff-role |
    | taro.sios  | my-manager-role、my-staff-role                   |
    | staff.sios | my-staff-role                                    |

    グループは、ログイン時にNextcloudで自動作成される。画面の表示名は`my-director-role`等だが、グループIDは`SAML_my-director-role`等になる。
    コマンドでも確認できる。
       $ docker exec -u www-data nextcloud php occ group:list
       $ docker exec -u www-data nextcloud php occ user:info boss.sios
7. Nextcloudの右上のアイコン > [ログアウト]を押し、Keycloakを経由してNextcloudのログイン画面に戻ることを確認する。
   (Keycloak管理画面 > Sessions で、該当ユーザのセッションが消えていることも確認する)

#### 4. (発展)部長のグループに管理設定を委任する

`my-director-role`を持つユーザ(部長)のグループだけに、Nextcloudの管理設定(一部)を使えるようにする。それ以外のユーザは一般ユーザのままにする。

Nextcloudには、Grafanaの`Admin/Editor/Viewer`のような名前付きのロールは無い。代わりに、「グループ」に権限を与える。
手順1〜3で、Keycloakのロールは既にNextcloudのグループ(`SAML_my-director-role`等)として連携済み。
ここでは、そのグループに「管理設定の委任」を行い、「Keycloakのロール → Nextcloudのグループ → 管理設定の委任」の連携を完成させる。

(補足) Nextcloudの完全な管理者は、標準の`admin`グループの所属者だけで、SAMLのグループ(`SAML_`付き)とは別物になる。
そのため、ここでは完全な管理者にはせず、委任で許可した管理設定だけを使えるようにする。

##### 4-1. 部長のグループに管理設定を委任する

1. ローカル管理者で、右上のアイコン > [管理者設定] > 左メニュー「管理」の[管理者権限]を開く。(UIが英語の場合は`Administration privileges`。http://localhost:8081/settings/admin/admindelegation でも開ける)
   (「ここではどのグループが、どの管理設定項目にアクセスできるか決めることができます。」と表示される画面)
2. 許可したい設定の項目の欄だけに、委任先のグループ`my-director-role`(ID: `SAML_my-director-role`)を選ぶ。ここでは、例として`共有 - Global`の1つだけにする。
   (他の欄は空のままにする。全ての欄に入れると、`SSO & SAML authentication`(SAML設定)や`ログ`等も部長に開放されてしまう)
   (グループは、手順3でログインしたときに作成されている。ここで選べない場合は、手順3の`boss.sios`のログインを確認する)
   コマンドでも設定できる。
       $ docker exec -u www-data nextcloud php occ admin-delegation:add 'OCA\Settings\Settings\Admin\Sharing' SAML_my-director-role
       $ docker exec -u www-data nextcloud php occ admin-delegation:show

##### 4-2. 動作確認

1. `boss.sios`でログインし直し、右上のアイコンのメニューから[設定]を開く。
   左メニューの「管理」に、手順4-1で許可した項目(`共有`)だけが表示され、開けることを確認する。
   (完全な管理者と違い、メニューに[管理者設定]は出ない。委任された項目は、[設定]画面の左メニューに現れる)
   (直接 http://localhost:8081/settings/admin/sharing を開いても確認できる)
2. `taro.sios`と`staff.sios`でログインし、左メニューに「管理」の項目が表示されない(一般ユーザ)ことを確認する。

##### 4-3. 注意点

- 委任は、`admin`グループの管理者(`admin / password`)の権限とは別物。委任できるのは、Nextcloudが委任に対応している設定(`admin-delegation:show`で一覧できる)だけで、アプリの管理などは委任できない。
  (部長に`admin`グループの完全な管理者権限を与えるには、グループ名に接頭辞が付かないように、`グループマッピング接頭辞`を空にして保存する必要がある。
  ただし、設定画面は変更のあった項目だけを送信するため、未設定から空への変更は画面の1回の保存ではできず、接頭辞を一度保存してから空に戻す2回の保存が必要になる。そのため、この手順では扱わない)
- `my-manager-role`等のグループは、ロールを外して再ログインすると、ユーザが外れる(所属ユーザが0になると、グループも削除される)。
- 部長でなくなったユーザは、グループから外れるため、委任された管理設定も使えなくなる。

#### 5. (発展)確認ポイント

- Keycloak管理画面 > Clients > nextcloud > [Client scopes] > [Evaluate] で、ユーザを指定して生成される情報を確認する。
- Keycloak管理画面 > Sessions で、SAMLクライアントのセッションが作成されていることを確認する。
- SSOを経由せずローカル管理者でログインしたいときは http://localhost:8081/login?direct=1 を使う。

#### トラブルシュート

- Keycloakで`Invalid requester`/`Client not found`と表示される
    -> KeycloakのClient IDとNextcloudのEntity IDが一致していない。
- Keycloakで`Invalid redirect uri`と表示される
    -> `Valid redirect URIs`がACS URLと一致していない。
- Nextcloudでログインに失敗する(署名検証エラー等)
    -> IdPのX.509証明書の貼り付けミス、またはIdentifier of the IdPの値の誤りを確認する。
- ログインできたがユーザ名が意図しない値になる
    -> Name ID formatと、UIDの属性マッピング(username)、Keycloakのマッパーを見直す。
- Keycloakでログイン後、Nextcloudで`内部サーバーエラー`になる
    -> 画面のリクエストIDで、以下のようにログを確認する。
       $ docker exec nextcloud grep <リクエストID> /var/www/html/data/nextcloud.log
       `Found an Attribute element with duplicated Name`の場合は、手順1-8の`role_list`の除去ができていない。
       `database is locked`の場合は、NextcloudのSQLiteの一時的なロック。もう一度ログインし直す。
- `boss.sios`が管理設定を使えない(グループに`SAML_my-director-role`が入らない、または委任されない)
    -> 次を確認する。
       ・グループに何も入らない場合は、Keycloakの`Full scope allowed`が Off で、`my-director-role`を割り当てているか、
         `Role list`の`Role attribute name`と、Nextcloudの`ユーザーグループをマップする属性`が同じ`groups`か。(手順1-9、1-10、2-6)
       ・グループはあるのに左メニューに「管理」の項目が出ない場合は、`SAML_my-director-role`への委任ができているか。(手順4-1)
         (完全な管理者ではないため、メニューの[管理者設定]は出ない。[設定]画面の左メニューを確認する)
- Nextcloudでログアウトすると、Keycloakで`ログアウトに失敗しました`と表示される
    -> 手順1-6の`Logout Service Redirect Binding URL`が未設定。
       (Keycloakのログに`Can't finish SAML logout as there is no logout binding set`が出る)
- [アプリ]に`SSO & SAML authentication`が表示されない
    -> 手順2-2の`occ app:install`で導入する。(フックが動かなかった場合は`docker compose logs nextcloud`で確認する)
- Keycloakでログイン後、Nextcloudのログイン画面に戻り、ログインとリダイレクトを繰り返す(ループする)
    -> `user_saml`が発行する`saml_data`クッキーが`SameSite=None`でSecure属性無し(HTTP)のため、Chromeに破棄されている。
       (NextcloudのACS処理が`Cookie was not present`となり、トップへ戻される)
       コンテナ作成時のフックで`SameSite=Lax`に変更済み。ループする場合は以下で変更し、Apacheを再読込する。
       (localhost同士はsame-siteのため、Laxでクッキーが送られる)
       $ docker exec nextcloud sh -c "sed -i \"s/\(saml_data', \\\$data, null, '\)None'/\1Lax'/\" custom_apps/user_saml/lib/Controller/SAMLController.php"
       $ docker exec nextcloud apache2ctl graceful
- ローカル管理者でログインできなくなった
    -> 以下でSAML設定を解除する。
       $ docker exec -u www-data nextcloud php occ config:app:set user_saml type --value=""


### GrafanaでOIDC連携構築

KeycloakがOP(OpenID Provider)、GrafanaがRP(Relying Party)になる。
Grafana側の設定は、管理画面(Generic OAuth)から行う。

#### 1. KeycloakにOIDCクライアントを作成する

1. http://localhost:8080/admin/ にログインし、`handson`レルムを選択する。
2. [Clients] > [Create client] を押し、以下を入力して[Next]。
    - Client type : OpenID Connect
    - Client ID   : grafana
    - Name        : grafana
3. [Capability config]で以下を設定して[Next]。
    - Client authentication : On
    - Standard flow         : On
    - (その他は既定のまま)
4. [Login settings]で以下を入力して[Save]。
    - Root URL            : http://localhost:3000/
    - Valid redirect URIs : http://localhost:3000/login/generic_oauth
    - Web origins         : http://localhost:3000
5. [Credentials]タブの`Client Secret`を控える。

#### 2. GrafanaにOIDCの設定をする

1. http://localhost:3000/ に`admin / password`でログインする。
2. [Administration] > [Authentication] > [Generic OAuth] を開き、以下を入力する。
    - Enabled              : On
    - Display name         : Keycloak
    - Client ID            : grafana
    - Client secret        : 手順1-5で控えたClient Secret
    - Scopes               : openid email profile
                             (既定で入っている`user:email`は必ず削除する。Keycloakに存在しないスコープのため認証が拒否される)
    - Auth URL             : http://localhost:8080/realms/handson/protocol/openid-connect/auth
    - Token URL            : http://keycloak:8080/realms/handson/protocol/openid-connect/token
    - API URL              : http://keycloak:8080/realms/handson/protocol/openid-connect/userinfo
    - Allow sign up        : On
    - Login attribute path : preferred_username
    - Name attribute path  : name
    - Use PKCE             : On (任意)
   ※Auth URLはブラウザが開くため`localhost`、Token/API URLはGrafanaコンテナが呼ぶため`keycloak`にする。
3. [Save]を押す。

#### 3. 動作確認

1. Grafanaからログアウトし(またはシークレットウィンドウで) http://localhost:3000/login を開く。
2. [Sign in with Keycloak]を押す。
3. Keycloakのログイン画面に遷移し、`staff.sios / staff.sios`でログインする。
4. Grafanaにログインでき、ユーザが`staff.sios`になっていることを確認する。
5. この時点ではロール未設定のため、権限は既定の`Viewer`になる。

#### 4. KeycloakのロールをGrafanaのロールにマッピングする

Keycloakのレルムロールは、アクセストークンの`realm_access.roles`に含まれる。
これをGrafanaのロールに変換する。

1. Keycloak管理画面 > Clients > grafana > [Client scopes] > `grafana-dedicated` > [Scope]タブを開き、
   `Full scope allowed`が On であることを確認する。
2. Grafanaの[Administration] > [Authentication] > [Generic OAuth] を開き、以下を設定して[Save]。
    - Role attribute path :
      contains(realm_access.roles[*], 'my-director-role') && 'Admin' || contains(realm_access.roles[*], 'my-manager-role') && 'Editor' || 'Viewer'
   (左から順に判定される。部長は複合ロールで`my-manager-role`も持つため、先に`my-director-role`を判定する)
3. 一度ログアウトし、ユーザを替えて再ログインして、以下になることを確認する。(ロールはログイン時に同期される)
    - boss.sios(部長)    : Admin   (my-director-role を持つ)
    - taro.sios(課長)    : Editor  (my-manager-role は持つが、my-director-role は持たない)
    - staff.sios(一般社員) : Viewer  (my-staff-role だけで、上記のどちらも持たない)
4. ロールは、ローカル管理者でログインして[Administration] > [Users and access] > [Users]で確認できる。

#### 5. (発展)確認ポイント

- Keycloak管理画面 > Clients > grafana > [Client scopes] > [Evaluate] で、ユーザを指定して生成されるアクセストークン/IDトークン/UserInfoの中身を確認する。
- http://localhost:8080/realms/handson/.well-known/openid-configuration で、Auth/Token/UserInfoの各エンドポイントを確認する。
- Keycloakのユーザからレルムロール(またはグループ)を外し、再ログイン後のGrafanaのロールが変わることを確認する。
- Grafanaが受け取ったIDトークンの中身は、`container/.env-grafana`の`GF_LOG_FILTERS=oauth.generic_oauth:debug`(設定済み)により、
  `docker logs grafana`に出力される。(ログイン時に`id_token`などを含むデバッグログが出る)
  ※このデバッグログはトークンを含むため、学習用途に限る。
  ※`.env-grafana`を変更した場合は、コンテナの再作成(`docker compose up -d --force-recreate grafana`)が必要。
    Grafanaにはボリュームが無いため、再作成すると管理画面(Generic OAuth)で設定した内容は消える。再度「2.」「4.」の設定をやり直すこと。

#### トラブルシュート

- Keycloakで`Invalid parameter: redirect_uri`と表示される
    -> `Valid redirect URIs`が`http://localhost:3000/login/generic_oauth`になっていない。
- Grafanaで`Login failed` / `Login provider denied login request`となり、Keycloakの画面に遷移しない
    -> Scopesに`user:email`(Grafanaの既定値)が残っている。削除して`openid email profile`だけにする。
       (`docker logs grafana`に`invalid_scope`/`Invalid scopes: user:email ...`が出る)
- Grafanaでログイン後にトークン取得エラーになる
    -> Token URLのホスト名が`keycloak`でなく`localhost`になっていないか確認する。(コンテナ内の`localhost`はGrafana自身を指す)
- Grafanaでクライアント認証エラーになる
    -> Client Secretの値を確認する。
- Grafanaで`Email is required`等のエラーになる
    -> Scopesに`email`が含まれているか確認する。
- 部長(`boss.sios`)や課長(`taro.sios`)でも`Viewer`になる
    -> Role attribute pathの記述(`my-director-role`、`my-manager-role`)と、Keycloakのユーザにロールが付与されているかを確認する。
       (一般社員(`staff.sios`)は`Viewer`で正しい)


### 独自実装した RP と RS で OAuth 連携確認

SAMLやOIDCの設定を体験する演習とは違い、ここは「できあがった構成を動かして観察する」演習。
設定は不要。ブラウザで操作し、画面に表示される通信の内容を見ながら、スコープとロールの違いを理解する。
題材は「経費精算」。一般社員が経費を申請し、課長が承認待ちを確認し、部長が承認する。

```
 ブラウザ ──(1)ログイン──▶ Keycloak(IdP)
    │                          │
    │◀──(2)code を付けて戻る────┘
    ▼
 Relying Party(RP) ──(3)codeをトークンに交換──▶ Keycloak
    │
    └──(5)アクセストークンを付けて API をリクエスト──▶ Resource Server(RS)
                                                        └ トークンのスコープとロールで許可/拒否を判断
```

- RP: http://localhost:8222/ (Spring MVC + Thymeleaf。Authorization Code + PKCE を手書きで実装)
- RS: http://localhost:8111/ (Spring Security の Resource Server。JWTを検証して許可を判断)
- ソース: `webapp/` (Gradleのマルチプロジェクト。`relying-party`と`resource-server`)

#### 前提

- 「前提(事前準備)」のとおり、コンテナの起動と`SETUP_HANDS-ON.sh`が完了していること。
- RPとRSは、コンテナの初回起動時にソースをビルドする。数分かかるため、以下が表示されるまで待つ。
    $ docker logs relying-party 2>&1 | grep "Started Application"
    $ docker logs resource-server 2>&1 | grep "Started Application"
  (Gradleのキャッシュは保存されるため、2回目以降は速い)
- RP/RSのコンテナを使うと、Keycloakの`KC_HOSTNAME`を`http://localhost:8080`に固定している。
  トークンの`iss`(発行者)が、ブラウザからでもコンテナからでも同じ値になる。

#### スコープとロール

| 種類     | 意味                                       | トークン上の場所      | このハンズオンでの値                                                              |
|----------|--------------------------------------------|---------------------|-------------------------------------------------------------------------------|
| スコープ | アプリ(RP)に許した操作(ユーザーが同意する)   | `scope`             | `expenses:read`(既定) / `expenses:write` / `expenses:approve`(いずれも任意)   |
| ロール   | ユーザーに与えられた役割(管理者が付与する)   | `realm_access.roles`| `my-staff-role`(一般社員) / `my-manager-role`(課長) / `my-director-role`(部長)    |

アプリ(Keycloakのクライアント)ごとに、付与できるスコープが違う。

| アプリ                                | 常に付与(default scope) | 要求したときだけ付与(optional scope) |
|-------------------------------------|---------------------------|------------------------------------|
| 経費申請アプリ (`app-expense-claim`)    | `expenses:read`           | `expenses:write`                   |
| 経費承認アプリ (`app-expense-approval`) | `expenses:read`           | `expenses:approve`                 |

画面では、optional scope(`expenses:write` / `expenses:approve`)を、アプリに関係なく自由に選んで要求できる。
ただし、そのアプリに割り当てていないスコープを要求すると、Keycloakは**ログインを拒否してエラー(`invalid_scope`)で戻す**。
どのスコープを付与するかは、RPではなくKeycloakのクライアント設定で決まる。

ユーザーと役職: `staff.sios`=一般社員、`taro.sios`=課長、`boss.sios`=部長。
上位のロールは下位のロールを含む(Keycloakの複合ロール)。部長のトークンには、`my-director-role`だけでなく、含まれる`my-manager-role`と`my-staff-role`も入る。

| 役職   | ユーザー   | 付与されるロール(トークンに入るもの)                                |
|--------|------------|-----------------------------------------------------------------------|
| 一般社員 | staff.sios | `my-staff-role`                                                       |
| 課長   | taro.sios  | `my-manager-role`、`my-staff-role`                                    |
| 部長   | boss.sios  | `my-director-role`、`my-manager-role`、`my-staff-role`                   |

RSの各APIは、次の条件で許可を判断する。(`ExpenseController`の`@PreAuthorize`)

| API                                  | 必要な条件                                                              |
|--------------------------------------|---------------------------------------------------------------------|
| `GET  /apis/whoami`                  | 認証のみ(トークンの中身を返す)                                          |
| `GET  /apis/expenses`                | スコープ `expenses:read` **かつ** ロール `my-staff-role`(一般社員以上)(自分が申請した経費だけ返す) |
| `POST /apis/expenses`                | スコープ `expenses:write` **かつ** ロール `my-staff-role`(一般社員以上)(経費の申請) |
| `GET  /apis/expenses/pending`        | スコープ `expenses:read` **かつ** ロール `my-manager-role`(課長以上)(承認待ちの一覧) |
| `POST /apis/expenses/{id}/approve`   | スコープ `expenses:approve` **かつ** ロール `my-director-role`(部長のみ)(経費の承認)       |
| `GET  /apis/expenses/approved`       | スコープ `expenses:read` **かつ** ロール `my-manager-role`(課長以上)(承認済みの一覧) |

- RSは、`aud`(宛先)に`api-expense`(経費API)か`api-cli-lab`(CLI実演用API)を含むトークンだけを受け付ける。宛先が違うトークンは401になる。
- `GET /apis/cli-lab/hello`は、CLIの実演で叩くための単純なAPI。スコープ`cli-lab:read`だけで許可し、経費のスコープ・ロールとは独立している。
- 経費のデータはRSのメモリ上にあり、初期データは3件(staff.siosの2件、taro.siosの1件、いずれも申請中)。RSを再起動すると初期状態に戻る。

#### 体験1: ログインして、トークンの中身を見る

1. http://localhost:8222/ を開く。
2. 最初、このRPはどのアプリでもない(画面に「いまのRP: このRPを振る舞わせるアプリを選択してログインしてください」と出ている)。
   アプリのラジオボタンで`経費申請アプリ`を選び、optionalスコープ(`expenses:write` / `expenses:approve`)は**どちらもチェックなし**のまま[ログイン]を押す。
   (ログインすると、このRPは、選んだアプリとして振る舞う。アプリを選んだだけでは、変わらない)
3. Keycloakのログイン画面で`staff.sios / staff.sios`(一般社員)でログインする。
   (ログイン画面は、アプリごとに専用のデザイン。経費申請アプリは薄い緑、経費承認アプリは薄い黄の背景。アプリ(client)ごとに、ログイン画面のテーマを変えられる)
4. 同意画面で、RPが要求している内容(「経費申請アプリ (app-expense-claim)へのアクセスを許可」と、「経費の参照 (expenses:read)」などのスコープ)を確認して[Yes]を押す。(スコープは「アプリに許すこと」)
5. RPに戻ったら、画面の以下を見る。
    - ページのタイトルが`Relying Party (RP)：経費申請アプリ`になり、背景が薄い緑になる。このRPが、経費申請アプリとして振る舞っている。(経費承認アプリでログインすると、背景は薄い黄色になる)
    - [取得したトークンの中身]: ユーザー、メール、スコープ(`expenses:read`)、ロール(`my-staff-role`)、宛先(`api-expense`)
    - [通信のトレース]: 1〜4の各ステップの通信内容。
      認可リクエスト → codeを持って戻る → codeをトークンに交換 → IDトークンの検証

#### 体験2: 一覧を見て、申請してみる(スコープ)

体験1のログインのまま、[APIをリクエスト]を試す。
結果はボタンのすぐ下に表示される。ページは読み直されないため、スクロール位置はそのままで、何度でも続けて試せる。
(最新の結果と、これまでの呼び出しの履歴、下の「通信のトレース」が更新される)
ボタンは罫線で区切り、色は主に使うアプリの目安を示す。緑は経費申請アプリ向け、オレンジは経費承認アプリ向け、青の`whoami`は共通。どのボタンも、選んだアプリに関係なく押せる。

1. `GET 経費の一覧(自分の分)`を押す。→ **200**。`expenses:read`とロール`my-staff-role`があるため。staff.siosが申請した2件が返る。
2. `POST 経費を申請する`を押す。→ **403**。レスポンスの`required`と`granted`を見比べる。申請に必要な`expenses:write`が、このトークンには無い。
3. `GET 承認待ちの一覧`を押す。→ **403**。スコープ`expenses:read`はあるが、課長以上のロール`my-manager-role`が無い。

#### 体験3: スコープを増やして、申請する

1. [ログアウト]を押す。(RPとKeycloakの両方のセッションが終了する)
2. `経費申請アプリ`、`expenses:write`に**チェックを入れて**、`staff.sios`でログインする。同意画面に「経費の申請 (expenses:write)」が増える。
   (ログイン中のまま、チェックを入れて[ログイン]を押しても、同じように試せる。同意画面で[いいえ]を押すと、新しいログインは行われないが、それまでのログイン状態は、そのまま残る)
3. `POST 経費を申請する`を押す。→ **201**。申請中の経費が作成される。
4. `GET 経費の一覧(自分の分)`を押す。→ **200**。申請した経費が増えている(3件)。

#### 体験4: 課長と部長で、承認待ちの一覧と承認を試す(スコープとロール)

1. ログアウトし、`経費承認アプリ`、`expenses:approve`に**チェックを入れて**、`staff.sios`(一般社員)でログインする。
2. `GET 承認待ちの一覧`を押す。→ **403**。`granted`にスコープ`expenses:read`はあるが、ロール`my-manager-role`が無い。
   (アプリには承認を許しているが、ユーザーは課長以上ではない)
3. ログアウトし、同じアプリ、`expenses:approve`にチェックを入れて、`taro.sios`(課長)でログインする。
   [取得したトークンの中身]のロールに、`my-manager-role`と、含まれる`my-staff-role`が入っている。
4. `GET 承認待ちの一覧`を押す。→ **200**。申請中の経費が全員分返る。(課長以上は一覧を見られる)
5. `POST 経費を承認する`を、IDを`1`にして押す。→ **403**。`granted`のロールに`my-director-role`が無い。
   (課長は一覧を見られるが、承認は部長だけ)
6. ログアウトし、同じアプリ、`expenses:approve`にチェックを入れて、`boss.sios`(部長)でログインする。
   [取得したトークンの中身]のロールに、`my-director-role`、`my-manager-role`、`my-staff-role`の3つが入っている。(複合ロール)
7. `POST 経費を承認する`を、IDを`1`にして押す。→ **200**。`status`が`承認済み`、`approvedBy`が`boss.sios`になる。
8. `GET 承認待ちの一覧`を押すと、承認した経費が消えている。
9. `GET 承認済みの一覧`を押す。→ **200**。承認した経費が`承認済み`で入っている。

#### 体験5: アプリの違いを見る(Keycloakがスコープを決める)

スコープを付与するか拒否するかは、RPではなくKeycloakのクライアント設定で決まる。

1. ログアウトし、`経費申請アプリ`、`expenses:approve`にチェックを入れて、[ログイン]を押す。
2. Keycloakのログイン画面は出ず、RPに戻って「ログインに失敗しました。」と表示される。`error: invalid_scope`、`Invalid scopes: openid expenses:approve`。
   申請アプリには`expenses:approve`を割り当てていない(Keycloakが許していない)ため、ユーザーが誰でも、ログイン自体が拒否される。
   [通信のトレース]の「2. Keycloakから戻る」にも、同じエラーが表示される。
3. `経費承認アプリ`に変えて、`expenses:write`にチェックを入れてログインする。→ 同じく`invalid_scope`。承認アプリには`expenses:write`を割り当てていない。
4. `経費申請アプリ`、`expenses:write`にチェックを入れて、`boss.sios`(部長)でログインする。→ ログインできる。
5. `GET 承認待ちの一覧`を押す。→ **200**。承認待ちの一覧は、`expenses:read`とロール`my-manager-role`で見られる。(スコープ`expenses:approve`は要らない)
6. `POST 経費を承認する`を、IDを`1`にして押す。→ **403**。ロール`my-director-role`はあるが、スコープ`expenses:approve`が無い。
   部長でも、申請アプリでは承認を要求できない。
7. ログアウトし、`経費承認アプリ`、チェックは**どちらも外して**、`boss.sios`でログインする。
8. `POST 経費を承認する`を、IDを`1`にして押す。→ **403**。ロールはあるが、スコープ`expenses:approve`を要求していない。

#### まとめ(期待される結果)

承認に関するAPI(承認待ちの一覧、承認済みの一覧、承認)は、スコープとロールの**両方**が必要。「このアプリに許したか(スコープ)」と「このユーザーに許されているか(ロール)」の両方を満たす必要がある。
ロールは、一般社員 < 課長 < 部長の3段階。承認待ちの一覧と承認済みの一覧は、読むスコープ(`expenses:read`)と課長以上のロール、承認は、承認のスコープ(`expenses:approve`)と部長のロールが要る。

| アプリ | optionalスコープ | ユーザー         | 一覧 | 申請 | 承認待ち | 承認 | 拒否の理由                                       |
|--------|-------------------|------------------|------|------|----------|------|--------------------------------------------------|
| 申請   | なし              | staff.sios(一般社員) | 200  | 403  | 403      | 403  | 申請はwriteスコープ無し。承認待ちと承認はロール不足    |
| 申請   | あり(write)      | staff.sios(一般社員) | 200  | 201  | 403      | 403  | 承認待ちと承認はロール不足                         |
| 申請   | あり(write)      | boss.sios(部長)    | 200  | 201  | 200      | 403  | 承認はapproveスコープ無し(申請アプリには割り当てていない) |
| 申請   | あり(approve)    | 誰でも           | -    | -    | -        | -    | **ログインが拒否される**(invalid_scope)             |
| 承認   | あり(write)      | 誰でも           | -    | -    | -        | -    | **ログインが拒否される**(invalid_scope)             |
| 承認   | なし              | boss.sios(部長)    | 200  | 403  | 200      | 403  | 承認はapproveスコープ無し                          |
| 承認   | あり(approve)    | staff.sios(一般社員) | 200  | 403  | 403      | 403  | ロール不足(課長以上ではない)                      |
| 承認   | あり(approve)    | taro.sios(課長)    | 200  | 403  | 200      | 403  | 承認はロール不足(部長のみ)                        |
| 承認   | あり(approve)    | boss.sios(部長)    | 200  | 403  | 200      | 200  | -                                                |

(表の「申請」「承認」はアプリ。「申請」列は`POST /apis/expenses`、「承認」列は`POST /apis/expenses/{id}/approve`の結果)

#### 興味のある人向け: 仕組みを読む

| 知りたいこと                                   | 見る場所                                                                            |
|------------------------------------------------|-------------------------------------------------------------------------------------|
| 認可リクエスト・トークン交換・PKCEの実装       | `webapp/relying-party/.../service/AuthorizationService.java`(ステップ順に並んでいる。入口と全体の流れは`controller/RelyingPartyController.java`) |
| 画面の表示(結果欄やトレースの部分更新を含む)     | `webapp/relying-party/src/main/resources/templates/index.html`、`fragments.html`    |
| トークンの検証、スコープ/ロールの権限への変換    | `webapp/resource-server/.../security/SecurityConfig.java`                           |
| APIごとの許可条件                              | `webapp/resource-server/.../controller/ExpenseController.java`の`@PreAuthorize`   |
| 経費データ(メモリ上)                          | `webapp/resource-server/.../service/ExpenseService.java`                            |
| 403のときに理由を返す処理                      | `webapp/resource-server/.../controller/ForbiddenAdvice.java`                        |
| 宛先(aud)の検証                                | `webapp/resource-server/src/main/resources/application.yaml`の`audiences`          |
| 条件の組み合わせごとのテスト                   | `webapp/resource-server/src/test/.../AccessControlTests.java`                       |
| Keycloak側の設定(クライアント、スコープ、audience、ロール、グループ)  | `setup/step04〜step12`                                                              |

試してみること:
- `ExpenseController`の`@PreAuthorize`を変更し(例: `my-director-role`を`my-manager-role`に)、以下で反映して、結果の違いを見る。
    $ cd container && docker compose restart resource-server
- RSを直接呼ぶと、アクセストークンが無いので401になる。レスポンスの`WWW-Authenticate`も見る。
    $ curl -i http://localhost:8111/apis/whoami
- Keycloak管理画面で、`staff.sios`を課長のグループ`my-manager-grp`に所属させて(Users > staff.sios > Groups)、再ログインすると承認待ちの一覧が見られるようになる。
- Keycloak管理画面 > Realm roles > `my-director-role` > [Associated roles] で、部長のロールが課長と一般社員のロールを含んでいること(複合ロール)を確認する。
- Keycloak管理画面 > Clients > app-expense-claim > [Client scopes] で、`expenses:write`を Optional から Default に変えると、チェックの有無にかかわらず付与される。
- Keycloak管理画面 > Clients > app-expense-claim > [Client scopes] で、`expenses:approve`を Optional として追加すると、申請アプリで`expenses:approve`を要求してもエラーにならず、付与される。(何を許すかはKeycloakの設定で決まる)
- `webapp/resource-server/src/main/resources/application.yaml`の`audiences`を別の値(例: `other-api`)に変えて、RSを再起動する。すべてのAPIが401になる。(宛先が違うトークンは受け付けない)

#### トラブルシュート

- http://localhost:8222/ にアクセスできない
    -> まだビルド中の可能性がある。`docker logs relying-party`で`Started Application`が出るまで待つ。
       ビルドに失敗している場合は、同じログにエラーが出る。
- ログイン後に「IDトークンの検証」が`NG`になる(`iss`が一致しない)
    -> Keycloakが`KC_HOSTNAME`の設定なしで起動している。`./CREATE_CONTAINER.sh`でコンテナを作り直す。
- Keycloakで`Invalid parameter: redirect_uri`と表示される
    -> クライアントの`Valid redirect URIs`が`http://localhost:8222/*`でない。`setup/step04`で作成したクライアントを使う。
- ログイン後、APIがすべて401になる
    -> RSの`issuer-uri`と、トークンの`iss`が一致していない。(上記の`KC_HOSTNAME`の件)
- ソースを変更したのに反映されない
    -> `docker compose restart relying-party resource-server`で、ソースを取り込み直す。


### GoogleアカウントでID連携(フェデレーション)構築

Google が IdP、Keycloak が「ブローカー」(Googleに対してはRP、アプリに対してはIdP)になる。
Keycloakのログイン画面で[Google]を選ぶと、Googleのログイン画面に移り、認証に成功すると、Keycloakに対応するユーザが作られる。
(ユーザの認証をGoogleに任せるため、Keycloakには、そのユーザのパスワードは保存されない)

```
 ブラウザ ──▶ アプリ(RP / Grafana など) ──▶ Keycloak ──[Googleでログイン]──▶ Google
                                                ▲                                │
                                                └────────(認証結果)───────────────┘
```

- 無料のGoogleアカウント(個人の`@gmail.com`でよい)を使う。Google Workspaceは不要。
- OAuthクライアントの作成に、課金設定やクレジットカードの登録は要らない。
- ブラウザがGoogleにアクセスでき、Keycloakのコンテナがインターネットに出られること。(ログイン後に、KeycloakがGoogleのサーバと直接通信する)

#### 1. GoogleでOAuthクライアントを作成する

Google Cloudコンソールの画面は、見直しが入ることがある。名前が違う場合は、近い項目を探す。

1. https://console.cloud.google.com/ にGoogleアカウントでログインし、プロジェクトを作成する。(例: `keycloak-handson`)
2. 左メニュー[APIとサービス] > [OAuth同意画面](新しい画面では[Google Auth Platform])を開き、[開始]を押して、以下を入力する。
    - アプリ名             : Keycloakハンズオン(任意)
    - ユーザーサポートメール : 自分のメールアドレス
    - 対象(ユーザーの種類)  : 外部
    - 連絡先メールアドレス   : 自分のメールアドレス
    - [Google APIサービスのユーザーデータに関するポリシーに同意]にチェックして[作成]
3. 公開ステータスが「テスト」であることを確認し、[テストユーザー]に、ログインに使うGoogleアカウントのメールアドレスを追加して保存する。
    - 「テスト」のままで使える。審査は要らない。
    - テストユーザー以外のアカウントは、ログインできない。(最大100人)
4. [認証情報](新しい画面では[クライアント]) > [認証情報を作成] > [OAuthクライアントID]を選び、以下を入力して[作成]する。
    - アプリケーションの種類 : ウェブ アプリケーション
    - 名前                   : keycloak(任意)
    - 承認済みのリダイレクトURI : http://localhost:8080/realms/handson/broker/google/endpoint
5. 表示される`クライアントID`と`クライアントシークレット`を控える。
    - シークレットは、他人に見せない。ファイルやGitにも保存しない。

#### 2. KeycloakにGoogleを登録する

1. http://localhost:8080/admin/ にログインし、`handson`レルムを選択する。
2. [Identity providers]を開き、[Google]を選ぶ。
3. 以下を入力して[Add]する。
    - Client ID     : 手順1-5で控えたクライアントID
    - Client Secret : 手順1-5で控えたクライアントシークレット
    - (その他は既定のまま)
4. 画面に表示される`Redirect URI`が、手順1-4で入力した値(`http://localhost:8080/realms/handson/broker/google/endpoint`)と同じことを確認する。
    - 違う場合は、Googleの[承認済みのリダイレクトURI]を、表示された値に直す。

#### 3. 動作確認

1. シークレットウィンドウで http://localhost:8080/realms/handson/account/ を開く。(アカウントコンソール)
2. Keycloakのログイン画面に、[Google]のボタンが出ていることを確認して、押す。
3. Googleのログイン画面に移る。手順1-3のテストユーザーのアカウントでログインする。
    - 「このアプリはGoogleで確認されていません」と表示された場合は、[続行](または[詳細] > [安全ではないページに移動])を選ぶ。(テスト中のアプリのため)
    - メールアドレスやプロフィールの共有に同意する。
4. 初回のみ、Keycloakの「アカウント情報の更新」の画面が出ることがある。内容を確認して[送信]する。
5. Keycloakのアカウントコンソールにログインできることを確認する。
6. 別のウィンドウで管理画面を開き、[Users]に、Googleのメールアドレスのユーザが作られていることを確認する。
    - そのユーザの[Identity provider links]タブに、`google`の連携が出ている。

#### 4. (発展)連携したユーザを、一般社員から課長に昇進させる

Googleの連携で作られたユーザは、`setup`で設定済みの「デフォルトグループ」により、最初から`my-staff-grp`(一般社員)に入る。
(新規ユーザの作成時に自動で入る。Googleの連携のほか、ログイン画面からの自己登録や、管理者が作ったユーザも同じ。確認は[Realm settings] > [User registration] > [Default groups])
昇進は、管理者がユーザを上位のグループに入れて行う。

1. 手順3の動作確認で作られたユーザの、グループを確認する。[Users] > 該当のユーザ > [Groups]に、`my-staff-grp`が入っている。
    - 手順3より前に作ったユーザには、デフォルトグループは付かない。(新規作成の時だけ効く) その場合は、[Join group]で`my-staff-grp`に追加するか、ユーザを削除して作り直す。
2. 一般社員として確認する。RPの画面(http://localhost:8222/)で`経費承認アプリ`を選んで[ログイン]し、Keycloakのログイン画面の[Google]を押して、Googleでログインする。
    - [取得したトークンの中身]のロールに、`my-staff-role`が入っている。
    - `GET 承認待ちの一覧`を押す。→ **403**。ロール`my-manager-role`が無い。
3. 昇進させる。管理画面で、[Users] > 該当のユーザ > [Groups] > [Join group]を押し、`my-manager-grp`に追加する。
    - `my-manager-role`は`my-staff-role`を含むため、`my-staff-grp`は外さなくてよい。
4. ロールはトークンの発行時に決まるため、RPの[ログアウト]を押し、もう一度Googleでログインする。
    - [取得したトークンの中身]のロールに、`my-manager-role`と、含まれる`my-staff-role`が入っている。
    - `GET 承認待ちの一覧`を押す。→ **200**。
5. (補足)IdPごとに、最初に入れるグループを変えたいときは、[Identity providers] > [google] > [Mappers] > [Add mapper]で、`Hardcoded Group`を使う。
    - これも、これから作られるユーザにだけ効く。

#### 5. (発展)確認ポイント

- Keycloakのアカウントコンソール(http://localhost:8080/realms/handson/account/) > [Account security] > [Linked accounts]に、`google`との連携が表示される。
- Keycloak管理画面 > [Users] > 連携したユーザ > [Credentials]に、パスワードが無い。(認証をGoogleに任せているため)
- Googleのアカウント設定の[セキュリティ] > [サードパーティのアクセス]で、このアプリへのアクセス許可を確認・取り消しできる。
- Googleでログインしたユーザでも、Grafana(OIDC連携)やRPにログインできる。(Keycloakの[Google]ボタンから入るだけで、アプリ側の設定は同じ)

#### トラブルシュート

- Googleの画面で`Error 400: redirect_uri_mismatch`と表示される
    -> Googleの[承認済みのリダイレクトURI]が、`http://localhost:8080/realms/handson/broker/google/endpoint`と完全に一致していない。
       (末尾のスラッシュ、レルム名`handson`、プロバイダのAlias`google`を確認する)
- Googleの画面で`Error 403: access_denied`(アプリがテスト中で、承認されたテスターのみアクセスできる)と表示される
    -> ログインに使うアカウントが、[テストユーザー]に追加されていない。追加する。
- Keycloakで`Unexpected error when authenticating with identity provider`と表示される
    -> Client Secretが違う、または、Keycloakのコンテナがインターネットに出られない。`docker logs keycloak`に、`invalid_client`などが出る。
- Keycloakのログイン画面に[Google]のボタンが出ない
    -> [Identity providers] > [google]の`Enabled`がOnか、`Hide on login page`がOffかを確認する。
- コンテナを作り直したら、[Google]のボタンが消えた
    -> Keycloakのデータは保存されないため、手順2から、やり直す。(Googleで作ったクライアントIDとシークレットは、そのまま使える)
