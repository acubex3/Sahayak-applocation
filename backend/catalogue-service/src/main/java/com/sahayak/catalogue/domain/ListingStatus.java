package com.sahayak.catalogue.domain;

/** PENDING_ACCEPTANCE listings stay hidden from customers until the partner accepts them. */
public enum ListingStatus {
    PENDING_ACCEPTANCE,
    ACTIVE,
    DELETED
}
