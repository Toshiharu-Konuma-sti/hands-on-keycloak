package jp.sios.apisl.handson.keycloak.ressrv.controller;

import java.util.LinkedHashMap;
import java.util.Map;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

// CLIで取得したアクセストークンで叩くための、単純なAPI。
// 経費のAPIとは別の宛先(aud: api-cli-lab)とスコープ(cli-lab:read)で保護する。
@RestController
@RequestMapping("/apis/cli-lab")
public class CliLabController {

	// 読むスコープ(cli-lab:read)だけで許可する。ロールは見ない
	@GetMapping("/hello")
	@PreAuthorize("hasAuthority('SCOPE_cli-lab:read')")
	public Map<String, Object> hello(@AuthenticationPrincipal Jwt jwt) {
		// echoは、トークンの中身をそのまま返したもの(APIが生成した結果はmessage)
		Map<String, Object> echo = new LinkedHashMap<>();
		echo.put("audience", jwt.getAudience());
		echo.put("scopes", jwt.getClaimAsString("scope"));

		Map<String, Object> body = new LinkedHashMap<>();
		body.put("message", "Hello, " + jwt.getClaimAsString("preferred_username") + "!");
		body.put("echo", echo);
		return body;
	}
}
