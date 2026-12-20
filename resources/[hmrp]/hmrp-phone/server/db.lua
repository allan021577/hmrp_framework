DBReady = false

CreateThread(function()
    local tables = {
        [[CREATE TABLE IF NOT EXISTS `hmrp_phone_contacts` (
          `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
          `citizenid` VARCHAR(16) NOT NULL,
          `name` VARCHAR(40) NOT NULL,
          `number` VARCHAR(20) NOT NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
        [[CREATE TABLE IF NOT EXISTS `hmrp_phone_messages` (
          `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
          `sender` VARCHAR(20) NOT NULL,
          `receiver` VARCHAR(20) NOT NULL,
          `message` TEXT NOT NULL,
          `kind` VARCHAR(10) NOT NULL DEFAULT 'text',
          `extra` VARCHAR(255) DEFAULT NULL,
          `is_read` TINYINT(1) NOT NULL DEFAULT 0,
          `sender_deleted` TINYINT(1) NOT NULL DEFAULT 0,
          `receiver_deleted` TINYINT(1) NOT NULL DEFAULT 0,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `sender` (`sender`, `receiver`),
          KEY `receiver` (`receiver`, `is_read`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
        [[CREATE TABLE IF NOT EXISTS `hmrp_phone_calls` (
          `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
          `caller` VARCHAR(20) NOT NULL,
          `receiver` VARCHAR(20) NOT NULL,
          `status` VARCHAR(12) NOT NULL,
          `duration` INT UNSIGNED NOT NULL DEFAULT 0,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `caller` (`caller`),
          KEY `receiver` (`receiver`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
        [[CREATE TABLE IF NOT EXISTS `hmrp_phone_posts` (
          `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
          `citizenid` VARCHAR(16) NOT NULL,
          `author` VARCHAR(60) NOT NULL,
          `message` VARCHAR(500) NOT NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
        [[CREATE TABLE IF NOT EXISTS `hmrp_phone_settings` (
          `citizenid` VARCHAR(16) NOT NULL,
          `settings` LONGTEXT NOT NULL,
          PRIMARY KEY (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
    }
    for _, q in ipairs(tables) do MySQL.query.await(q) end
    DBReady = true
end)
