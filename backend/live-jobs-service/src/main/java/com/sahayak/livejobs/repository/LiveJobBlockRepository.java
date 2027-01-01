package com.sahayak.livejobs.repository;

import com.sahayak.livejobs.domain.LiveJobBlock;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface LiveJobBlockRepository extends JpaRepository<LiveJobBlock, UUID> {

    List<LiveJobBlock> findByBlockerIdOrderByCreatedAtDesc(UUID blockerId);

    List<LiveJobBlock> findByBlockerId(UUID blockerId);

    List<LiveJobBlock> findByBlockedUserId(UUID blockedUserId);

    Optional<LiveJobBlock> findByBlockerIdAndBlockedUserId(UUID blockerId, UUID blockedUserId);

    @Query("""
            select count(block) > 0 from LiveJobBlock block
            where (block.blockerId = :firstUser and block.blockedUserId = :secondUser)
               or (block.blockerId = :secondUser and block.blockedUserId = :firstUser)
            """)
    boolean existsBetween(@Param("firstUser") UUID firstUser,
                          @Param("secondUser") UUID secondUser);
}
