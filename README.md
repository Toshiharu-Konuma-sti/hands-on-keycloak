# Keycloak Identity Provider Playground

[![GitHub License](https://img.shields.io/github/license/Toshiharu-Konuma-sti/hands-on-keycloak?style=flat-square)](https://github.com/Toshiharu-Konuma-sti/hands-on-keycloak/blob/main/LICENSE)
[![GitHub last commit](https://img.shields.io/github/last-commit/Toshiharu-Konuma-sti/hands-on-keycloak?style=flat-square)](https://github.com/Toshiharu-Konuma-sti/hands-on-keycloak/commits)
[![Docker](https://img.shields.io/badge/Docker-Container-blue?style=flat-square&logo=docker&logoColor=white)](https://www.docker.com/)
[![Keycloak](https://img.shields.io/badge/Keycloak-IdP-4D4D4D?style=flat-square&logo=keycloak&logoColor=white)](https://www.keycloak.org/)
[![Nextcloud](https://img.shields.io/badge/Nextcloud-SAML%20SP-0082C9?style=flat-square&logo=nextcloud&logoColor=white)](https://nextcloud.com/)
[![Grafana](https://img.shields.io/badge/Grafana-OIDC%20RP-F46800?style=flat-square&logo=grafana&logoColor=white)](https://grafana.com/)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-RP%20%26%20RS-6DB33F?style=flat-square&logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Google](https://img.shields.io/badge/Google-ID%20Federation-4285F4?style=flat-square&logo=google&logoColor=white)](https://cloud.google.com/)

> **Practical resources and Docker configurations for hands-on learning of Keycloak as an identity provider (SSO, SAML, OIDC / OAuth 2.0, and identity federation).**

## 📖 Overview

This repository is a comprehensive starter kit designed for hands-on learning of **Keycloak as an Identity Provider (IdP)**.  
By leveraging Docker Compose, you can instantly spin up a full SSO environment on your local machine to experiment with SAML-based and OIDC-based single sign-on, scope/role-based access control for APIs with OAuth 2.0, multi-factor authentication (TOTP), passwordless passkey authentication, and identity federation with an external identity provider.

The Keycloak `handson` realm (clients, scopes, groups, realm roles, and users) is provisioned by a set of scripts that call the Keycloak Admin REST API, so you can focus on the integration itself.

### 🚀 Tech Stack

- **Keycloak**: Open-source Identity Provider (IdP) providing SSO, user/group/role management, and SAML / OIDC support.
- **Nextcloud**: File-sharing platform used as a SAML Service Provider (SP) via the `user_saml` app.
- **Grafana**: Observability platform used as an OIDC Relying Party (RP), including mapping Keycloak roles to Grafana roles.
- **Relying Party (Spring Boot)**: Sample web application (expense claim / approval) that logs in with the Authorization Code Flow and calls APIs with an access token.
- **Resource Server (Spring Boot)**: Sample REST API that validates JWT access tokens and controls access by scopes and roles.
- **Maildev**: Development SMTP server to receive and inspect the emails sent by Keycloak (e.g., email verification).
- **Google Cloud (OAuth)**: External identity provider used to practice identity federation (social login).
