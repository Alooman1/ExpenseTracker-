# Future Improvements

## 1. Reset Password

Implement a password reset flow to allow users to securely recover access to their accounts.

## 2. Improve Transaction Categorization

The current SMS synchronization pipeline does not reliably identify all transactions, resulting in inaccurate categorization.

Possible improvements:

* Improve transaction extraction from SMS messages.
* Seed and maintain a merchant database for accurate category mapping.
* Integrate a merchant enrichment API.
* Use an LLM-based categorization pipeline for merchants that cannot be identified through existing mappings.

## 3. Bank Statement Import for iOS Users

Since iOS restricts SMS access, provide an option to import transactions from bank statements.

Privacy considerations:

* Parse statements locally on the device.
* Extract only transaction data required by the application.
* Discard uploaded statements immediately after processing.
* Ensure no statement files are stored on servers.

## 4. Replace Insights with Financial Planning

Remove the current Insights tab and replace it with a Financial Planning section.

The application should guide users toward better financial decisions through personalized nudges based on:

* Age
* Income
* Spending patterns
* Liabilities
* Future goals
* Hobbies and interests
* Financial responsibilities

The objective is to help users build healthier financial habits and make informed financial decisions.
