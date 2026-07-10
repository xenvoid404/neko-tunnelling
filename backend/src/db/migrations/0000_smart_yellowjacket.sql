CREATE TABLE `users` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`protocol` text NOT NULL,
	`username` text NOT NULL,
	`password` text NOT NULL,
	`limit_ip` integer DEFAULT 0 NOT NULL,
	`used_ip` integer DEFAULT 0 NOT NULL,
	`limit_quota` integer DEFAULT 0 NOT NULL,
	`used_quota` integer DEFAULT 0 NOT NULL,
	`status` text NOT NULL,
	`expired_at` integer NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX `unique_username_per_protocol` ON `users` (`protocol`,`username`);