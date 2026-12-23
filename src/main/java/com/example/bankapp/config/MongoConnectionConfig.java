package com.example.bankapp.config;

import org.bson.Document;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.mongodb.core.MongoTemplate;

/**
 * Verifies MongoDB connectivity on application startup so misconfigurations
 * fail fast......................................................
 */
@Configuration
public class MongoConnectionConfig {

    private static final Logger log = LoggerFactory.getLogger(MongoConnectionConfig.class);

    @Bean
    @ConditionalOnProperty(name = "app.mongodb.verify-on-startup", havingValue = "true", matchIfMissing = true)
    public ApplicationRunner mongoConnectionVerifier(MongoTemplate mongoTemplate) {
        return args -> {
            Document result = mongoTemplate.executeCommand(new Document("ping", 1));
            log.info("Successfully connected to MongoDB database '{}' (ping ok={})",
                    mongoTemplate.getDb().getName(), result.get("ok"));
        };
    }
}
