# Business Problem

## Context

A fictional digital retailer sends coupons to customers through marketing campaigns. Each coupon applies to a defined set of products. Historical data records which customer-coupon impressions were redeemed.

## Core question

**Which offers work, for whom, and how can future targeting become more relevant?**

## Analytical questions

1. What is the overall and campaign-level offer adoption?
2. Do campaign type, duration or coupon breadth associate with different redemption rates?
3. Which customer behaviours associate with redemption?
4. Are offers more successful when they align with categories the customer recently purchased?
5. Can historical customer and offer features rank future redemption propensity?
6. What controls and data limitations must be visible to decision makers?

## Outputs

- reusable MySQL analytics tables;
- Power BI performance and customer-relevance dashboard;
- a simple propensity-ranking model;
- targeting/lift analysis;
- documented data-quality and responsible-AI controls.

## Non-goals

- proving causal incremental revenue;
- identifying merchant performance when merchant data does not exist;
- assigning a specific transaction coupon discount to a `coupon_id`;
- building an advanced black-box ML system.
