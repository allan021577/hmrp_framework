-- HMRP Framework database schema
-- Safe to run multiple times (uses IF NOT EXISTS).

CREATE TABLE IF NOT EXISTS `hmrp_users` (
  `license` VARCHAR(60) NOT NULL,
  `name` VARCHAR(100) NOT NULL DEFAULT '',
  `discord` VARCHAR(60) DEFAULT NULL,
  `max_characters` TINYINT UNSIGNED NOT NULL DEFAULT 3,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_seen` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_characters` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(16) NOT NULL,
  `license` VARCHAR(60) NOT NULL,
  `slot` TINYINT UNSIGNED NOT NULL DEFAULT 1,
  `firstname` VARCHAR(50) NOT NULL,
  `lastname` VARCHAR(50) NOT NULL,
  `dob` VARCHAR(10) NOT NULL,
  `gender` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `nationality` VARCHAR(50) NOT NULL DEFAULT 'American',
  `phone` VARCHAR(20) DEFAULT NULL,
  `accounts` LONGTEXT NOT NULL,
  `job` VARCHAR(50) NOT NULL DEFAULT 'unemployed',
  `job_grade` INT NOT NULL DEFAULT 0,
  `job_duty` TINYINT(1) NOT NULL DEFAULT 1,
  `position` LONGTEXT DEFAULT NULL,
  `metadata` LONGTEXT DEFAULT NULL,
  `inventory` LONGTEXT DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_played` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `citizenid` (`citizenid`),
  KEY `license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_transactions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(16) NOT NULL,
  `account` VARCHAR(30) NOT NULL,
  `action` ENUM('add','remove','set') NOT NULL,
  `amount` BIGINT NOT NULL,
  `balance` BIGINT NOT NULL,
  `reason` VARCHAR(255) NOT NULL DEFAULT '',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `citizenid` (`citizenid`),
  KEY `created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_inventories` (
  `id` VARCHAR(100) NOT NULL,
  `items` LONGTEXT NOT NULL,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_society_accounts` (
  `job` VARCHAR(50) NOT NULL,
  `balance` BIGINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- hmrp-banking (also created automatically when the resource starts)

CREATE TABLE IF NOT EXISTS `hmrp_bank_accounts` (
  `id` VARCHAR(12) NOT NULL,
  `type` ENUM('savings','shared') NOT NULL,
  `owner` VARCHAR(16) NOT NULL,
  `label` VARCHAR(50) NOT NULL,
  `balance` BIGINT NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `owner` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_bank_account_members` (
  `account_id` VARCHAR(12) NOT NULL,
  `citizenid` VARCHAR(16) NOT NULL,
  `added_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`account_id`, `citizenid`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_bank_cards` (
  `citizenid` VARCHAR(16) NOT NULL,
  `card_number` VARCHAR(19) NOT NULL,
  `pin_hash` VARCHAR(255) NOT NULL,
  `locked` TINYINT(1) NOT NULL DEFAULT 0,
  `failed_attempts` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`citizenid`),
  UNIQUE KEY `card_number` (`card_number`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- hmrp-appearance (also created automatically when the resource starts)

CREATE TABLE IF NOT EXISTS `hmrp_appearance` (
  `citizenid` VARCHAR(16) NOT NULL,
  `skin` LONGTEXT NOT NULL,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_outfits` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(16) NOT NULL,
  `name` VARCHAR(40) NOT NULL,
  `outfit` LONGTEXT NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
