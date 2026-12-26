module Dorkbuilder
  module Profiles
    DEFINITIONS = {
      "wordpress" => {
        description: "WordPress installs, plugins, misconfigurations and uploads",
        templates: [
          "site:{DOMAIN} inurl:wp-content",
          "site:{DOMAIN} inurl:wp-admin",
          "site:{DOMAIN} inurl:wp-config",
          "site:{DOMAIN} inurl:readme.html",
          "site:{DOMAIN} intitle:\"Index of\" wp-content/uploads",
          "site:{DOMAIN} filetype:sql intext:\"wp_users\"",
          "cache:{DOMAIN} inurl:wp-login.php"
        ]
      },
      "drupal" => {
        description: "Drupal sites, file dumps and configuration exposure",
        templates: [
          "site:{DOMAIN} inurl:/sites/default/files",
          "site:{DOMAIN} intitle:\"Index of\" sites/default",
          "site:{DOMAIN} filetype:sql intext:drupal",
          "site:{DOMAIN} inurl:user/login",
          "site:{DOMAIN} inurl:cron.php",
          "site:{DOMAIN} intext:\"settings.php\" filetype:php"
        ]
      },
      "gitlab" => {
        description: "Self-hosted GitLab instances, pipelines and project indexes",
        templates: [
          "site:{DOMAIN} inurl:/users/sign_in",
          "site:{DOMAIN} intitle:GitLab intext:Administrator",
          "site:{DOMAIN} inurl:.gitlab-ci.yml",
          "site:{DOMAIN} intitle:\"Index of\" gitlab",
          "site:{DOMAIN} inurl:/public/projects",
          "site:{DOMAIN} filetype:yml intext:\"gitlab-runner\""
        ]
      },
      "jenkins" => {
        description: "Jenkins CI dashboards, nodes and exposed consoles",
        templates: [
          "site:{DOMAIN} intitle:\"Dashboard [Jenkins]\"",
          "site:{DOMAIN} inurl:/jenkins/",
          "site:{DOMAIN} inurl:/script intitle:Jenkins",
          "site:{DOMAIN} inurl:/computer/ intitle:Nodes",
          "site:{DOMAIN} intitle:\"Index of\" jenkins",
          "site:{DOMAIN} inurl:/job/ intext:console"
        ]
      },
      "cameras" => {
        description: "Network cameras, webcam panels and live video endpoints",
        templates: [
          "site:{DOMAIN} inurl:video.cgi",
          "site:{DOMAIN} inurl:viewerframe?mode=motion",
          "intitle:\"webcamXP 5\"",
          "intitle:\"Live View / - AXIS\" inurl:axis-cgi",
          "inurl:CgiStart?page=Single intitle:NetworkCamera",
          "intitle:\"Network Camera\" intext:live"
        ]
      },
      "documents" => {
        description: "Exposed office documents, reports and spreadsheets",
        templates: [
          "site:{DOMAIN} filetype:pdf",
          "site:{DOMAIN} filetype:docx",
          "site:{DOMAIN} filetype:xlsx",
          "site:{DOMAIN} filetype:pptx",
          "site:{DOMAIN} filetype:doc intext:confidential",
          "site:{DOMAIN} filetype:csv intext:password"
        ]
      },
      "backups" => {
        description: "Backup archives and directory listings left on web roots",
        templates: [
          "site:{DOMAIN} filetype:bak",
          "site:{DOMAIN} filetype:old",
          "site:{DOMAIN} intitle:\"Index of\" backup",
          "site:{DOMAIN} inurl:backup intitle:\"Index of\"",
          "site:{DOMAIN} inurl:.git intitle:\"Index of\"",
          "site:{DOMAIN} inurl:.svn intitle:\"Index of\""
        ]
      },
      "envfiles" => {
        description: "Environment files leaking credentials and application secrets",
        templates: [
          "site:{DOMAIN} filetype:env",
          "site:{DOMAIN} intitle:\"Index of\" .env",
          "site:{DOMAIN} inurl:.env.local",
          "site:{DOMAIN} filetype:env intext:DB_PASSWORD",
          "site:{DOMAIN} filetype:env intext:APP_KEY",
          "site:{DOMAIN} filetype:ini intext:\"password =\""
        ]
      },
      "sqlfiles" => {
        description: "Dumped SQL databases and query logs",
        templates: [
          "site:{DOMAIN} filetype:sql",
          "site:{DOMAIN} filetype:sql inurl:dump",
          "site:{DOMAIN} intitle:\"Index of\" sql",
          "site:{DOMAIN} filetype:sql intext:\"INSERT INTO\"",
          "site:{DOMAIN} inurl:database.sql",
          "site:{DOMAIN} filetype:bak inurl:db"
        ]
      },
      "adminpanels" => {
        description: "Admin panels, login portals and management consoles",
        templates: [
          "site:{DOMAIN} inurl:admin",
          "site:{DOMAIN} intitle:admin",
          "site:{DOMAIN} inurl:administrator",
          "site:{DOMAIN} inurl:login intext:password",
          "site:{DOMAIN} intitle:\"Index of\" admin",
          "site:{DOMAIN} inurl:cpanel",
          "cache:{DOMAIN}/admin"
        ]
      }
    }.freeze

    module_function

    def all
      DEFINITIONS
    end

    def names
      DEFINITIONS.keys
    end

    def exist?(name)
      DEFINITIONS.key?(name)
    end

    def get(name)
      DEFINITIONS[name]
    end

    def fetch(name)
      raise UnknownProfileError, "unknown profile: #{name} (available: #{names.join(', ')})" unless exist?(name)

      DEFINITIONS[name]
    end
  end
end
