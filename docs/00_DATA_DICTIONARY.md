# Data Dictionary

## train.csv
Grain: one historical customer-coupon-campaign impression.

- `id`: unique impression ID
- `campaign_id`: campaign key
- `coupon_id`: coupon key
- `customer_id`: customer key
- `redemption_status`: target; 0 not redeemed, 1 redeemed

## campaign_data.csv
Grain: one campaign.

- `campaign_id`
- `campaign_type`: anonymised X/Y
- `start_date`
- `end_date`

## coupon_item_mapping.csv
Grain: one valid coupon-item pair.

- `coupon_id`
- `item_id`

## customer_demographics.csv
Grain: one customer where demographics are available.

- `customer_id`
- `age_range`
- `marital_status`
- `rented`
- `family_size`
- `no_of_children`
- `income_bracket`

## customer_transaction_data.csv
Grain: transaction line / customer-item-date record as supplied.

- `date`
- `customer_id`
- `item_id`
- `quantity`
- `selling_price`
- `other_discount`
- `coupon_discount`

Important: `coupon_discount` does not contain `coupon_id`.

## item_data.csv
Grain: one item.

- `item_id`
- `brand`
- `brand_type`: Local / Established
- `category`

## test.csv
Grain: one future customer-coupon-campaign impression to score.

- `id`
- `campaign_id`
- `coupon_id`
- `customer_id`
