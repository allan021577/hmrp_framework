-- Tables are created automatically so the resource also works on servers
-- deployed before hmrp-banking existed. (Also in sql/hmrp.sql.)
DBReady = false

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_bank_accounts` (
          `id` VARCHAR(12) NOT NULL,
          `type` ENUM('savings','shared') NOT NULL,
          `owner` VARCHAR(16) NOT NULL,
          `label` VARCHAR(50) NOT NULL,
          `balance` BIGINT NOT NULL DEFAULT 0,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `owner` (`owner`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_bank_account_members` (
          `account_id` VARCHAR(12) NOT NULL,
          `citizenid` VARCHAR(16) NOT NULL,
          `added_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`account_id`, `citizenid`),
          KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_bank_account_transactions` (
          `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
          `account_id` VARCHAR(60) NOT NULL,
          `citizenid` VARCHAR(16) DEFAULT NULL,
          `action` ENUM('add','remove') NOT NULL,
          `amount` BIGINT NOT NULL,
          `balance` BIGINT NOT NULL,
          `reason` VARCHAR(255) NOT NULL DEFAULT '',
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `account_id` (`account_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_bank_cards` (
          `citizenid` VARCHAR(16) NOT NULL,
          `card_number` VARCHAR(19) NOT NULL,
          `pin_hash` VARCHAR(255) NOT NULL,
          `locked` TINYINT(1) NOT NULL DEFAULT 0,
          `failed_attempts` TINYINT UNSIGNED NOT NULL DEFAULT 0,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`citizenid`),
          UNIQUE KEY `card_number` (`card_number`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_bank_invoices` (
          `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
          `sender_citizenid` VARCHAR(16) DEFAULT NULL,
          `sender_name` VARCHAR(100) NOT NULL,
          `recipient_citizenid` VARCHAR(16) NOT NULL,
          `society` VARCHAR(50) DEFAULT NULL,
          `amount` BIGINT NOT NULL,
          `reason` VARCHAR(255) NOT NULL DEFAULT '',
          `status` ENUM('unpaid','paid','cancelled') NOT NULL DEFAULT 'unpaid',
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          `paid_at` TIMESTAMP NULL DEFAULT NULL,
          PRIMARY KEY (`id`),
          KEY `recipient` (`recipient_citizenid`, `status`),
          KEY `sender` (`sender_citizenid`, `status`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    DBReady = true
end)
