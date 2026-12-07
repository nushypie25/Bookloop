-- MySQL dump 10.13  Distrib 8.0.45, for Win64 (x86_64)
--
-- Host: localhost    Database: bookloop_db
-- ------------------------------------------------------
-- Server version	8.0.45

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `books`
--

DROP TABLE IF EXISTS `books`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `books` (
  `id` int NOT NULL AUTO_INCREMENT,
  `title` varchar(255) NOT NULL,
  `author` varchar(255) DEFAULT NULL,
  `price` decimal(10,2) DEFAULT NULL,
  `category` varchar(100) DEFAULT NULL,
  `description` text,
  `image_url` varchar(500) DEFAULT NULL,
  `user_id` int DEFAULT NULL,
  `location` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=36 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `books`
--

LOCK TABLES `books` WRITE;
/*!40000 ALTER TABLE `books` DISABLE KEYS */;
INSERT INTO `books` VALUES (29,'Create Your Own Business','James Muhdor',330.00,'Story','good book','/uploads/1793733983801-007f5b62c21f.jpg',3,NULL),(30,'Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ”Î±ÂºÆ’Î±ÂºÃ§','Î±ÂªÃ²Î±Âªâ•›Î±ÂªÂ£Î±ÂºÃ‡ Î±ÂªÂ¿Î±ÂªÂ£Î±Âªâ–‘Î±ÂºÃ¼Î±Âªâ–“ Î±ÂªÃ§Î±Âªâ••Î±Âªâ–“Î±Âªâ•›Î±ÂªÂ«',270.00,'Story','Î±ÂªÃ»Î±ÂºÃ¼Î±ÂªÂ¼ Î±ÂªÂ¡Î±Âªâ•›Î±Âªâ–“Î±ÂºÃ¯ Î±ÂªÃ…Î±ÂªÃ²Î±ÂªÆ’Î±Âªâ•› Î±ÂªÂ¼Î±ÂªÃ§','/uploads/1793771005144-aead902748ee.jpg',3,NULL),(31,'Academic Writing','Stephen Baily',330.00,'Academic','','/uploads/1793774229591-281c1666a47e.jpg',3,NULL),(32,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','Î±ÂªÃ²Î±Âªâ•›Î±ÂªÂ£Î±ÂºÃ‡ Î±ÂªÂ¿Î±ÂªÂ£Î±Âªâ–‘Î±ÂºÃ¼Î±Âªâ–“ Î±ÂªÃ§Î±Âªâ••Î±Âªâ–“Î±Âªâ•›Î±ÂªÂ«',390.00,'Story','Î±ÂªÃ Î±ÂªÂ¿Î±ÂºÃ§Î±ÂªÃ² Î±Âªâ••Î±ÂºÃ¼Î±ÂªÂ¿Î±ÂºÃ¬Î±ÂªÂªÎ±Âªâ–‘ Î±ÂªÂ¼Î±ÂªÃ§','/uploads/1794336291427-630067def929.jpg',3,'University of Chittagong'),(33,'Î±ÂªÂªÎ±Âªâ”Î±ÂªÂ¬Î±ÂºÃ¼ Î±ÂªÂ¿Î±Âªâ•›Î±ÂªÂ«Î±ÂºÃ¬Î±ÂªÂ¼Î±Âªâ•›Î±Âªâ–‘ Î±ÂªÆ’Î±ÂºÃ¼','Î±ÂªÂ«Î±ÂºÃ¼Î±Âªâ•£Î±Âªâ•›Î±ÂªÂ«Î±ÂºÃ¬Î±ÂªÂ«Î±ÂªÂª Î±ÂªÂ£Î±Âªâ•›Î±ÂªÂ½Î±Âªâ–‘ Î±ÂªÃ§Î±ÂªÃ²Î±ÂªÂ¼Î±Âªâ•›Î±Âªâ–“',270.00,'Story','Good book','/uploads/1794340448565-ffc310c9385f.jpg',3,'Chittagong University'),(34,'Story Thieves','James Riley',260.00,'Story','Just wonderful','/uploads/1794340547813-bdd641f446aa.jpg',3,'University Of Chittagong'),(35,'Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“ Î±ÂªÂ¿Î±Âªâ•›Î±ÂªÃœÎ±ÂºÃ§Î±Âªâ–‘ Î±ÂªÃ§Î±ÂªÃ±Î±Âªâ”Î±ÂªÃ²Î±ÂªÃ‘Î±Âªâ•›','Î±ÂªÂ«Î±Âªâ•›Î±ÂªÂ¿Î±Âªâ”Î±ÂªÃ² Î±ÂªÂ¼Î±ÂªÂ¿Î±ÂºÃ¬Î±ÂªÂªÎ±ÂºÃ¬Î±ÂªÂ»Î±ÂºÃ¯Î±ÂªÂ¬Î±Âªâ•›Î±ÂªÂºÎ±ÂºÃ¬Î±ÂªÂ»Î±Âªâ•›Î±ÂºÆ’',260.00,'Story','Î±ÂªÃ¹Î±ÂºÃ¬Î±ÂªÂ»Î±Âªâ•›Î±ÂªÂ«Î±ÂºÃ¬Î±ÂªÂ» Î±ÂªÃ­Î±Âªâ•›Î±ÂªÃ²Î±ÂºÃ¬Î±ÂªÃ±Î±Âªâ•›Î±Âªâ–‘Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÃ²Î±Âªâ•›Î±Âªâ•£Î±Âªâ”Î±ÂªÂ¿Î±ÂºÃ‡','https://res.cloudinary.com/fosumgmv/image/upload/v1796315486/bookloop/books/baavpbjzh18usdtegb4u.jpg',3,'Chittagong University');
/*!40000 ALTER TABLE `books` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `buy_requests`
--

DROP TABLE IF EXISTS `buy_requests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `buy_requests` (
  `id` int NOT NULL AUTO_INCREMENT,
  `book_title` varchar(255) NOT NULL,
  `book_price` varchar(50) NOT NULL,
  `status` varchar(30) DEFAULT 'Pending',
  `requested_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `book_id` int DEFAULT NULL,
  `buyer_id` int DEFAULT NULL,
  `seller_id` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `buy_requests`
--

LOCK TABLES `buy_requests` WRITE;
/*!40000 ALTER TABLE `buy_requests` DISABLE KEYS */;
INSERT INTO `buy_requests` VALUES (1,'Computer Networks','Î±Âºâ”‚600.00','Pending','2026-10-13 15:55:30',NULL,NULL,NULL),(2,'Computer Networks','Î±Âºâ”‚600.00','Pending','2026-10-13 15:56:06',NULL,NULL,NULL),(3,'Harry Potter and the Philosopher\'s Stone','Î±Âºâ”‚380.00','Pending','2026-10-14 05:17:59',NULL,NULL,NULL),(4,'Computer Networks','Î±Âºâ”‚600.00','Pending','2026-10-14 06:15:25',NULL,NULL,NULL),(5,'Story Thieves','260.00','Pending','2026-11-25 15:10:55',34,9,3);
/*!40000 ALTER TABLE `buy_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `contact_messages`
--

DROP TABLE IF EXISTS `contact_messages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `contact_messages` (
  `id` int NOT NULL AUTO_INCREMENT,
  `book_title` varchar(255) NOT NULL,
  `message` text NOT NULL,
  `status` varchar(30) DEFAULT 'Unread',
  `sent_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `sender_id` int DEFAULT NULL,
  `receiver_id` int DEFAULT NULL,
  `book_id` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `contact_messages`
--

LOCK TABLES `contact_messages` WRITE;
/*!40000 ALTER TABLE `contact_messages` DISABLE KEYS */;
INSERT INTO `contact_messages` VALUES (1,'Computer Networks','hi','Unread','2026-10-13 16:45:48',NULL,NULL,NULL),(2,'Computer Networks','is this available?','Unread','2026-10-13 16:46:11',NULL,NULL,NULL),(3,'Harry Potter and the Philosopher\'s Stone','is this book available?','Unread','2026-10-14 05:18:22',NULL,NULL,NULL),(4,'Story Thieves','I want buy this','Unread','2026-11-25 16:32:42',9,3,34),(5,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','Is this available?','Unread','2026-11-25 18:25:36',9,3,32),(6,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','yes','Unread','2026-11-25 19:13:39',3,9,32),(7,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','okay','Unread','2026-11-25 19:18:29',9,3,32),(8,'Story Thieves','Send your location','Unread','2026-11-25 19:46:00',3,9,34);
/*!40000 ALTER TABLE `contact_messages` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `exchange_requests`
--

DROP TABLE IF EXISTS `exchange_requests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `exchange_requests` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int DEFAULT NULL,
  `book_title` varchar(255) NOT NULL,
  `status` varchar(30) DEFAULT 'Pending',
  `requested_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `exchange_date` date DEFAULT NULL,
  `book_id` int DEFAULT NULL,
  `seller_id` int DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_exchange_user` (`user_id`),
  CONSTRAINT `fk_exchange_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `exchange_requests`
--

LOCK TABLES `exchange_requests` WRITE;
/*!40000 ALTER TABLE `exchange_requests` DISABLE KEYS */;
INSERT INTO `exchange_requests` VALUES (1,NULL,'The Alchemist ','Pending','2026-10-13 16:09:33',NULL,NULL,NULL),(2,NULL,'Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ”Î±ÂºÆ’Î±ÂºÃ§','Pending','2026-11-10 12:46:25','2026-11-25',NULL,NULL),(3,3,'Create Your Own Business','Pending','2026-11-10 13:28:25','2026-11-26',NULL,NULL),(4,3,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','Pending','2026-11-10 19:42:43','2026-11-28',NULL,NULL),(5,3,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','Pending','2026-11-24 19:42:36','2026-12-03',NULL,NULL),(6,3,'Î±ÂªÂªÎ±Âªâ”Î±ÂªÂ¬Î±ÂºÃ¼ Î±ÂªÂ¿Î±Âªâ•›Î±ÂªÂ«Î±ÂºÃ¬Î±ÂªÂ¼Î±Âªâ•›Î±Âªâ–‘ Î±ÂªÆ’Î±ÂºÃ¼','Pending','2026-11-24 23:56:24','2026-12-25',NULL,NULL),(7,3,'Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”','Pending','2026-11-25 07:01:58','2026-11-27',NULL,NULL),(8,9,'Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ”Î±ÂºÆ’Î±ÂºÃ§','Pending','2026-11-25 16:01:39','2026-11-28',30,3),(9,9,'Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ”Î±ÂºÆ’Î±ÂºÃ§','Pending','2026-11-25 16:01:40','2026-11-28',30,3);
/*!40000 ALTER TABLE `exchange_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notifications`
--

DROP TABLE IF EXISTS `notifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notifications` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `actor_id` int DEFAULT NULL,
  `type` varchar(50) NOT NULL,
  `title` varchar(150) NOT NULL,
  `message` text NOT NULL,
  `related_id` int DEFAULT NULL,
  `is_read` tinyint(1) DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `actor_id` (`actor_id`),
  CONSTRAINT `notifications_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `notifications_ibfk_2` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notifications`
--

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
INSERT INTO `notifications` VALUES (1,3,9,'like','New Like','Someone liked your review.',3,1,'2026-11-24 19:47:03'),(2,3,9,'like','New Like','Someone liked your review.',4,1,'2026-11-25 14:03:46'),(3,3,9,'comment','New Comment','Someone commented on your review.',4,1,'2026-11-25 14:06:27'),(4,3,9,'comment','New Comment','Someone commented on your review.',3,0,'2026-11-25 14:24:33'),(5,3,9,'buy_request','New Buy Request','Someone requested to buy Story Thieves',5,0,'2026-11-25 15:10:55'),(6,3,9,'exchange_request','New Exchange Request','Someone requested to exchange Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ”Î±ÂºÆ’Î±ÂºÃ§',8,0,'2026-11-25 16:01:39'),(7,3,9,'exchange_request','New Exchange Request','Someone requested to exchange Î±ÂªÂ¬Î±ÂºÃ¼Î±ÂªÃ±Î±ÂºÃ¼Î±Âªâ–“Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ”Î±ÂºÆ’Î±ÂºÃ§',9,0,'2026-11-25 16:01:40'),(8,3,9,'message','New Message','You received a message about Story Thieves',4,1,'2026-11-25 16:32:42'),(9,3,9,'message','New Message','You received a message about Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”',5,0,'2026-11-25 18:25:36'),(10,9,3,'message','New Message','You received a message about Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”',6,1,'2026-11-25 19:13:39'),(11,3,9,'message','New Message','You received a message about Î±ÂªÂ¼Î±Âªâ”Î±Âªâ•–Î±ÂºÃ§Î±Âªâ–‘ Î±ÂªÂ¼Î±Âªâ•›Î±ÂªÃ¼Î±Âªâ•¢Î±Âªâ”',7,1,'2026-11-25 19:18:29'),(12,9,3,'message','New Message','You received a message about Story Thieves',8,0,'2026-11-25 19:46:00');
/*!40000 ALTER TABLE `notifications` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `review_comments`
--

DROP TABLE IF EXISTS `review_comments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `review_comments` (
  `id` int NOT NULL AUTO_INCREMENT,
  `post_id` int NOT NULL,
  `user_id` int NOT NULL,
  `parent_comment_id` int DEFAULT NULL,
  `comment_text` text NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `post_id` (`post_id`),
  KEY `user_id` (`user_id`),
  KEY `parent_comment_id` (`parent_comment_id`),
  CONSTRAINT `review_comments_ibfk_1` FOREIGN KEY (`post_id`) REFERENCES `review_posts` (`id`) ON DELETE CASCADE,
  CONSTRAINT `review_comments_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `review_comments_ibfk_3` FOREIGN KEY (`parent_comment_id`) REFERENCES `review_comments` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `review_comments`
--

LOCK TABLES `review_comments` WRITE;
/*!40000 ALTER TABLE `review_comments` DISABLE KEYS */;
INSERT INTO `review_comments` VALUES (3,3,3,NULL,'Nice','2026-11-10 19:45:32','2026-11-10 19:45:32'),(4,3,3,3,'Thank you','2026-11-10 19:45:42','2026-11-10 19:45:42'),(5,3,9,3,'Sounds good','2026-11-24 19:51:51','2026-11-24 19:51:51'),(6,4,9,NULL,'Oh really!Then I have to read itâ‰¡Æ’Ã¿Ã¬','2026-11-25 14:06:27','2026-11-25 14:06:27'),(7,3,9,NULL,'I will also try to read this book','2026-11-25 14:24:33','2026-11-25 14:24:33');
/*!40000 ALTER TABLE `review_comments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `review_posts`
--

DROP TABLE IF EXISTS `review_posts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `review_posts` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `book_id` int DEFAULT NULL,
  `custom_book_title` varchar(255) DEFAULT NULL,
  `rating` int NOT NULL,
  `review_text` text NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `book_id` (`book_id`),
  CONSTRAINT `review_posts_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `review_posts_ibfk_2` FOREIGN KEY (`book_id`) REFERENCES `books` (`id`) ON DELETE CASCADE,
  CONSTRAINT `review_posts_chk_1` CHECK ((`rating` between 1 and 5))
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `review_posts`
--

LOCK TABLES `review_posts` WRITE;
/*!40000 ALTER TABLE `review_posts` DISABLE KEYS */;
INSERT INTO `review_posts` VALUES (3,3,32,NULL,5,'I really feel good by reading this book.Suggest you to read also','2026-11-10 19:45:15'),(4,3,33,NULL,3,'interesting books','2026-11-25 07:02:37'),(5,3,34,NULL,3,'I dont find it interesting','2026-12-05 18:23:49'),(6,3,34,NULL,3,'Bad book','2026-12-05 18:24:36');
/*!40000 ALTER TABLE `review_posts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `review_reactions`
--

DROP TABLE IF EXISTS `review_reactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `review_reactions` (
  `id` int NOT NULL AUTO_INCREMENT,
  `post_id` int NOT NULL,
  `user_id` int NOT NULL,
  `reaction` enum('like','dislike') NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `post_id` (`post_id`,`user_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `review_reactions_ibfk_1` FOREIGN KEY (`post_id`) REFERENCES `review_posts` (`id`) ON DELETE CASCADE,
  CONSTRAINT `review_reactions_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `review_reactions`
--

LOCK TABLES `review_reactions` WRITE;
/*!40000 ALTER TABLE `review_reactions` DISABLE KEYS */;
INSERT INTO `review_reactions` VALUES (10,3,9,'like','2026-11-24 19:47:03'),(11,3,3,'like','2026-11-25 06:15:31'),(13,4,9,'like','2026-11-25 14:03:46'),(14,4,3,'like','2026-11-25 15:11:57');
/*!40000 ALTER TABLE `review_reactions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `saved_reviews`
--

DROP TABLE IF EXISTS `saved_reviews`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `saved_reviews` (
  `id` int NOT NULL AUTO_INCREMENT,
  `post_id` int NOT NULL,
  `user_id` int NOT NULL,
  `saved_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `post_id` (`post_id`,`user_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `saved_reviews_ibfk_1` FOREIGN KEY (`post_id`) REFERENCES `review_posts` (`id`) ON DELETE CASCADE,
  CONSTRAINT `saved_reviews_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `saved_reviews`
--

LOCK TABLES `saved_reviews` WRITE;
/*!40000 ALTER TABLE `saved_reviews` DISABLE KEYS */;
/*!40000 ALTER TABLE `saved_reviews` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(100) NOT NULL,
  `username` varchar(30) DEFAULT NULL,
  `email` varchar(150) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `is_verified` tinyint(1) NOT NULL DEFAULT '0',
  `is_phone_verified` tinyint(1) NOT NULL DEFAULT '0',
  `verification_otp` varchar(6) DEFAULT NULL,
  `otp_expires_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`),
  UNIQUE KEY `username` (`username`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (3,'Nusrat Jahan','nusrat123','nusrat.cu.cse@gmail.com','01893335783','$2b$10$N/cGBzx2uVfnpLDwnNiJLecgK7QxwIuHUKr07gmztSU/GMhbDuM.W',1,0,NULL,NULL),(9,'Maryam Tasnim','maryam22','afrinnusratjahan47@gmail.com','01700000001','$2b$10$qpt0FoW/aMMDUSxi//hqz.lF2N1U0cmc4lbZMhohPg7j6WXTRKJ16',1,1,'235002','2026-11-08 03:06:23');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-07  1:06:02

