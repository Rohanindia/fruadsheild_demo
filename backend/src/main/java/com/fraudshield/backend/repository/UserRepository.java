package com.fraudshield.backend.repository;

import com.fraudshield.backend.entity.User;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Spring Data JPA repository for {@link User}.
 * Derived query method names generate SQL automatically without manual boilerplate.
 */
public interface UserRepository extends JpaRepository<User, Long> {

    boolean existsByEmailIgnoreCase(String email);

    Optional<User> findByEmailIgnoreCase(String email);

    java.util.List<User> findAllByOrderByCreatedAtDesc();
}
