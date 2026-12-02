#!/bin/sh
# アプリストアは応答が遅く、`occ app:install`が固まるとApacheが起動しない。
# タイムアウトとリトライを設け、失敗してもコンテナ起動は止めない(失敗時は手動で導入する)。
for i in 1 2 3; do
	timeout 300 php occ app:install user_saml && break
	echo "WARN: failed to install user_saml (attempt $i/3)."
done

# user_samlはsaml_dataをSameSite=Noneで発行するが、HTTPではSecure属性が付かずChromeが破棄してログインがループする。
# localhost同士はsame-siteなのでLaxで足りる。
SAML_CTRL=custom_apps/user_saml/lib/Controller/SAMLController.php
if [ -f "$SAML_CTRL" ]; then
	sed -i "s/\(saml_data', \$data, null, '\)None'/\1Lax'/" "$SAML_CTRL"
else
	echo "WARN: user_saml is not installed. Install it manually from the Apps page."
fi
