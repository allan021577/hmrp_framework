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


-- ---------------------------------------------------------------------------
-- hmrp-phone
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hmrp_phone_contacts` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(16) NOT NULL,
  `name` VARCHAR(40) NOT NULL,
  `number` VARCHAR(20) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_phone_messages` (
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_phone_calls` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `caller` VARCHAR(20) NOT NULL,
  `receiver` VARCHAR(20) NOT NULL,
  `status` VARCHAR(12) NOT NULL,
  `duration` INT UNSIGNED NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `caller` (`caller`),
  KEY `receiver` (`receiver`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_phone_posts` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(16) NOT NULL,
  `author` VARCHAR(60) NOT NULL,
  `message` VARCHAR(500) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_phone_settings` (
  `citizenid` VARCHAR(16) NOT NULL,
  `settings` LONGTEXT NOT NULL,
  PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- hmrp-hud
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hmrp_vehicle_mileage` (
  `plate` VARCHAR(12) NOT NULL,
  `km` DOUBLE NOT NULL DEFAULT 0,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- hmrp-dealership (owned vehicles; a garage can use this table too)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hmrp_player_vehicles` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(50) NOT NULL,
  `plate` VARCHAR(8) NOT NULL,
  `model` VARCHAR(50) NOT NULL,
  `props` LONGTEXT NULL,
  `state` VARCHAR(16) NOT NULL DEFAULT 'out',
  `garage` VARCHAR(50) NULL,
  `fuel` FLOAT NOT NULL DEFAULT 100,
  `engine` FLOAT NOT NULL DEFAULT 1000,
  `body` FLOAT NOT NULL DEFAULT 1000,
  `price` INT NOT NULL DEFAULT 0,
  `purchased_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `plate` (`plate`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- hmrp-mechanic: part condition per plate
CREATE TABLE IF NOT EXISTS `hmrp_vehicle_condition` (
  `plate` VARCHAR(12) NOT NULL,
  `data` LONGTEXT NOT NULL,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- hmrp-mechanic: tuning, work orders, service history
CREATE TABLE IF NOT EXISTS `hmrp_vehicle_tuning` (
  `plate` VARCHAR(12) NOT NULL,
  `data` LONGTEXT NOT NULL,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_mechanic_workorders` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `shop` VARCHAR(50) NOT NULL,
  `plate` VARCHAR(12) NOT NULL,
  `citizenid` VARCHAR(50) NOT NULL,
  `owner_name` VARCHAR(100) NULL,
  `vehicle` VARCHAR(100) NULL,
  `notes` VARCHAR(500) NULL,
  `status` VARCHAR(20) NOT NULL DEFAULT 'open',
  `price` INT NOT NULL DEFAULT 0,
  `created_by` VARCHAR(100) NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `shop` (`shop`, `status`),
  KEY `plate` (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `hmrp_mechanic_history` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `plate` VARCHAR(12) NOT NULL,
  `kind` VARCHAR(20) NOT NULL,
  `detail` VARCHAR(255) NOT NULL,
  `amount` INT NOT NULL DEFAULT 0,
  `mechanic` VARCHAR(100) NULL,
  `shop` VARCHAR(50) NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `plate` (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Doors made in game with /doorlock (hmrp-doorlock). Doors from its config file are not stored here.
CREATE TABLE IF NOT EXISTS `hmrp_doors` (
  `id` VARCHAR(64) NOT NULL,
  `data` LONGTEXT NOT NULL,
  `locked` TINYINT(1) NOT NULL DEFAULT 1,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Portable benches placed by players (hmrp-crafting). Crafting XP is kept in each character's metadata (craftingxp).
CREATE TABLE IF NOT EXISTS `hmrp_crafting_benches` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `type` VARCHAR(32) NOT NULL,
  `citizenid` VARCHAR(16) NOT NULL,
  `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL, `heading` FLOAT NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`), KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ID cards and licences (hmrp-idcard). The card itself is an inventory item; this is the record behind it.
CREATE TABLE IF NOT EXISTS `hmrp_licenses` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(50) NOT NULL,
  `type` VARCHAR(32) NOT NULL,
  `number` VARCHAR(16) NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `dob` VARCHAR(20) NULL,
  `gender` VARCHAR(2) NULL,
  `rank` VARCHAR(50) NULL,
  `department` VARCHAR(60) NULL,
  `issued_at` DATE NOT NULL,
  `expires_at` DATE NULL,
  `issued_by` VARCHAR(100) NULL,
  `revoked` TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `number` (`number`),
  UNIQUE KEY `holder` (`citizenid`, `type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
