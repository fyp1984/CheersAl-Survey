module.exports = {
  apps: [
    /**
     * =========================
     * Xiaoju Survey（正式环境）
     * =========================
     */
    {
      name: "xiaoju-survey-server",
      script: "dist/main.js",
      cwd: "/home/FYP/xiaoju-survey/server",

      exec_mode: "fork",
      instances: 1,

      node_args: "-r dotenv/config",

      env: {
        NODE_ENV: "production",
        DOTENV_CONFIG_PATH: "/home/FYP/xiaoju-survey/server/.env.production",

        // ⭐ 强制指定 Xiaoju 使用 survey 库
        XIAOJU_SURVEY_MONGO_DB_NAME: "survey"
      },

      autorestart: true,
      watch: false
    },

    /**
     * =========================
     * MiniSurvey（并行实例）
     * =========================
     */
    {
      name: "minisurvey-server",
      script: "dist/main.js",
      cwd: "/home/FYP/xiaoju-survey/server",

      exec_mode: "fork",
      instances: 1,

      node_args: "-r dotenv/config",

      env: {
        NODE_ENV: "minisurvey",
        DOTENV_CONFIG_PATH: "/home/FYP/xiaoju-survey/server/.env.minisurvey",

        // ⭐ 强制指定 MiniSurvey 使用 minisurvey 库
        XIAOJU_SURVEY_MONGO_DB_NAME: "minisurvey"
      },

      autorestart: false,
      watch: false,

      kill_timeout: 8000,
      listen_timeout: 10000,
      stop_exit_codes: [0]
    }
  ]
};
