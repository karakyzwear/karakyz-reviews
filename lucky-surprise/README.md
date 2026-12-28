# KARAKYZ WEAR Lucky Surprise

A Kyrgyz/Russian mobile-first prize reveal page hosted under the existing KARAKYZ reviews GitHub Pages site.

## Live path
https://karakyzwear.github.io/karakyz-reviews/lucky-surprise/

## Setup
1. Open the existing Supabase project used by the KARAKYZ reviews website.
2. Open SQL Editor and run `setup.sql`.
3. The script seeds nine prize types and sample weighted odds (sum 100), creates 100 unique card tokens, and returns QR URLs.
4. Export the final SELECT result as CSV. Generate one QR per `qr_url` and print one unique QR on each loyalty card.
5. Test one card end-to-end before printing the full batch.

## Important
- Each QR must contain its own unique `card` token. Do not print one shared QR on every card.
- Each token can be redeemed once. The server-side RPC locks the card row and chooses the prize; the browser cannot choose or alter the prize.
- Prize weights in `setup.sql` are sample settings. Adjust them in `lucky_prizes` before launch to match the store's margin and gift budget.
- The existing review QR should be replaced by the Lucky Surprise QR on the loyalty card, or the review QR can be kept as a separate second QR.
- The current publishable Supabase key is intentionally public and protected by RLS; never put a service-role key in this page.
