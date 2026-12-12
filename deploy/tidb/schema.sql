-- 初回公開用。既存 DB のレコードは含めず、ジャンルの初期値だけを登録する。

CREATE DATABASE IF NOT EXISTS kojanmap;

USE kojanmap;

CREATE TABLE IF NOT EXISTS `genre` (
  `genreId` int NOT NULL AUTO_INCREMENT,
  `genreName` enum('food','event','scene','store','emergency','other') NOT NULL,
  `color` varchar(6) NOT NULL,
  PRIMARY KEY (`genreId`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `place` (
  `placeId` int NOT NULL AUTO_INCREMENT,
  `numPost` int NOT NULL,
  `latitude` double NOT NULL,
  `longitude` double NOT NULL,
  PRIMARY KEY (`placeId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `user` (
  `googleId` varchar(50) NOT NULL,
  `gmail` varchar(100) NOT NULL,
  `role` enum('user','business','admin') NOT NULL,
  `registrationDate` datetime NOT NULL,
  `deletedAt` datetime DEFAULT NULL,
  PRIMARY KEY (`googleId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `ask` (
  `askId` int NOT NULL AUTO_INCREMENT,
  `date` datetime NOT NULL,
  `subject` varchar(100) NOT NULL,
  `text` text NOT NULL,
  `userId` varchar(50) NOT NULL,
  `askFlag` tinyint(1) NOT NULL,
  PRIMARY KEY (`askId`),
  KEY `userId` (`userId`),
  CONSTRAINT `ask_ibfk_1` FOREIGN KEY (`userId`) REFERENCES `user` (`googleId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `block` (
  `blockId` int NOT NULL AUTO_INCREMENT,
  `blockerId` varchar(50) NOT NULL,
  `blockedId` varchar(50) NOT NULL,
  PRIMARY KEY (`blockId`),
  KEY `blockerId` (`blockerId`),
  KEY `blockedId` (`blockedId`),
  CONSTRAINT `block_ibfk_1` FOREIGN KEY (`blockerId`) REFERENCES `user` (`googleId`),
  CONSTRAINT `block_ibfk_2` FOREIGN KEY (`blockedId`) REFERENCES `user` (`googleId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `business` (
  `businessId` int NOT NULL AUTO_INCREMENT,
  `businessName` varchar(50) NOT NULL,
  `kanaBusinessName` varchar(50) NOT NULL,
  `zipCode` varchar(7) DEFAULT NULL,
  `address` varchar(100) NOT NULL,
  `phone` varchar(15) DEFAULT NULL,
  `registDate` datetime NOT NULL,
  `profileImage` blob,
  `userId` varchar(50) NOT NULL,
  `placeId` int DEFAULT NULL,
  PRIMARY KEY (`businessId`),
  KEY `userId` (`userId`),
  KEY `business_ibfk_2` (`placeId`),
  CONSTRAINT `business_ibfk_1` FOREIGN KEY (`userId`) REFERENCES `user` (`googleId`),
  CONSTRAINT `business_ibfk_2` FOREIGN KEY (`placeId`) REFERENCES `place` (`placeId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `businessReq` (
  `requestId` int NOT NULL AUTO_INCREMENT,
  `name` varchar(50) NOT NULL,
  `address` varchar(100) NOT NULL,
  `phone` varchar(15) DEFAULT NULL,
  `userId` varchar(50) NOT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'pending',
  `createdAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`requestId`),
  KEY `userId` (`userId`),
  CONSTRAINT `businessReq_ibfk_1` FOREIGN KEY (`userId`) REFERENCES `user` (`googleId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `post` (
  `postId` int NOT NULL AUTO_INCREMENT,
  `placeId` int NOT NULL,
  `userId` varchar(50) NOT NULL,
  `postDate` datetime NOT NULL,
  `title` varchar(50) NOT NULL,
  `text` text NOT NULL,
  `postImage` longblob,
  `numReaction` int NOT NULL DEFAULT 0,
  `numView` int NOT NULL DEFAULT 0,
  `genreId` int NOT NULL,
  `deletedAt` datetime DEFAULT NULL,
  PRIMARY KEY (`postId`),
  KEY `post_deleted_at` (`deletedAt`),
  KEY `userId` (`userId`),
  KEY `post_ibfk_1` (`placeId`),
  KEY `post_ibfk_3` (`genreId`),
  CONSTRAINT `post_ibfk_1` FOREIGN KEY (`placeId`) REFERENCES `place` (`placeId`),
  CONSTRAINT `post_ibfk_2` FOREIGN KEY (`userId`) REFERENCES `user` (`googleId`),
  CONSTRAINT `post_ibfk_3` FOREIGN KEY (`genreId`) REFERENCES `genre` (`genreId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `sessions` (
  `sessionId` varchar(255) NOT NULL,
  `googleId` varchar(50) NOT NULL,
  `expiry` datetime NOT NULL,
  PRIMARY KEY (`sessionId`),
  KEY `googleId` (`googleId`),
  CONSTRAINT `session_ibfk_1` FOREIGN KEY (`googleId`) REFERENCES `user` (`googleId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `reaction` (
  `reactionId` int NOT NULL AUTO_INCREMENT,
  `userId` varchar(50) NOT NULL,
  `postId` int NOT NULL,
  `createdAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`reactionId`),
  KEY `userId` (`userId`),
  KEY `reaction_ibfk_2` (`postId`),
  CONSTRAINT `reaction_ibfk_1` FOREIGN KEY (`userId`) REFERENCES `user` (`googleId`),
  CONSTRAINT `reaction_ibfk_2` FOREIGN KEY (`postId`) REFERENCES `post` (`postId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `report` (
  `reportId` int NOT NULL AUTO_INCREMENT,
  `userId` varchar(50) NOT NULL,
  `postId` int NOT NULL,
  `reason` text NOT NULL,
  `date` datetime NOT NULL,
  `reportFlag` tinyint(1) NOT NULL DEFAULT 0,
  `removeFlag` tinyint(1) NOT NULL DEFAULT 0,
  `deletedAt` datetime DEFAULT NULL,
  PRIMARY KEY (`reportId`),
  KEY `report_deleted_at` (`deletedAt`),
  KEY `userId` (`userId`),
  KEY `report_ibfk_2` (`postId`),
  CONSTRAINT `report_ibfk_1` FOREIGN KEY (`userId`) REFERENCES `user` (`googleId`),
  CONSTRAINT `report_ibfk_2` FOREIGN KEY (`postId`) REFERENCES `post` (`postId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO `genre` VALUES (1,'food','FF2E00'),(2,'event','FFA400'),(3,'scene','00E500'),(4,'store','008AFF'),(5,'emergency','B600FF'),(6,'other','CDCCD4')
ON DUPLICATE KEY UPDATE genreId = genreId;
