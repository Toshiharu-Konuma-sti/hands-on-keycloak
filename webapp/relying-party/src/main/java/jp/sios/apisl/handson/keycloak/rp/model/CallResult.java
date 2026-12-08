package jp.sios.apisl.handson.keycloak.rp.model;

import java.util.List;

import org.springframework.http.HttpStatus;

// 画面の「結果」と「履歴」に表示する、API呼び出し1回分の記録
public record CallResult(int seq, String method, String path, int status, String message,
		String required, List<String> grantedScopes, List<String> grantedRoles, String request, String response) {

	public String statusClass() {
		return status >= 200 && status < 300 ? "ok" : "ng";
	}

	// 「200 OK」「403 Forbidden」のような表示用。理由句が分からないステータスは数字だけにする
	public String statusLabel() {
		return labelOf(status);
	}

	public static String labelOf(int status) {
		HttpStatus s = HttpStatus.resolve(status);
		return s == null ? String.valueOf(status) : status + " " + s.getReasonPhrase();
	}
}
