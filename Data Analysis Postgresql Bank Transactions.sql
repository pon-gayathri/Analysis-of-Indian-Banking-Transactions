create table Indian_Banking_Transactions(Transaction_Id varchar(15), Customer_Id varchar(15), Transaction_Date date, 
Transaction_Time time, Account_Type varchar(15), Transaction_Type varchar(15), Transaction_Amount decimal(10,2),
Transaction_Direction varchar(10), Account_Balance decimal(15,2), Merchant_Category varchar(15), State varchar(15),
Credit_Score int, Has_Loan int,	Loan_Type varchar(10), Emi_Amount decimal(10,2), Transaction_Status	varchar(15),
Channel varchar(15), Kyc_Status varchar(10), Is_Fraud int, Transaction_Hour int, Transaction_Year int,
Transaction_Month varchar(15), Time_Of_The_Day varchar(20));

select * from indian_banking_transactions;

-- Business Insights

/* Q1. For each account type,show the total number of customers and count of customers who were the victim of fraud transactions. 
       calculate the fraud victim percentage and rank the account type based on fraud victim percentage.*/

select e.account_type, 
	   count(Distinct(e.customer_id)) as fraud_victim_customers,
	   t.total_customers,
	   round((count(Distinct(e.customer_id)) * 100.0 / t.total_customers),1) as fraud_victim_percentage,
	   dense_rank() over(
	                     order by round((count(Distinct(e.customer_id)) * 100.0 / t.total_customers),1) desc
						 ) as fraud_status_rank
from indian_banking_transactions e 
join
    (select account_type, 
	        count(Distinct(customer_id)) as total_customers
     from indian_banking_transactions
     group by account_type) as t
on e.account_type = t.account_type
where is_fraud = 1
group by e.account_type, t.total_customers;

/* Q2. For each merchant category, show which transaction type was used the most. Rank the transaction types 
       based on the number of transactions and show only the top 3 transaction types in each merchant category*/

select merchant_category, 
       transaction_type, 
	   types_total, 
	   total_transactions, 
	   percentage, 
	   transaction_types_rank
from
    (select e.merchant_category, 
            e.transaction_type, 
	        count(e.transaction_id) as types_total,
	        t.total_transactions,
	        round((count(e.transaction_id) * 100/ t.total_transactions),2) as percentage,
	        dense_rank() over
			                (partition by e.merchant_category 
							 order by count(e.transaction_id) desc) as transaction_types_rank
     from indian_banking_transactions e
     join
         (select merchant_category, 
		         count(transaction_id) as total_transactions
          from indian_banking_transactions
          group by merchant_category
		  ) t
     on e.merchant_category = t.merchant_category
     group by e.merchant_category, e.transaction_type, t.total_transactions) as subquery
where transaction_types_rank <= 3;
	 
-- Q3. Which state contributes the most to the fraud transactions made in UPI?
select state, 
       transaction_type, 
	   is_fraud, 
	   count(transaction_id) as number_of_transactions
from indian_banking_transactions
where transaction_type = 'UPI' 
      and 
	  is_fraud = 1
group by state, transaction_type, is_fraud
order by number_of_transactions desc
limit 1;

-- Q4.show the transaction types where the total number of unsuccessful transactions are higher than that of successful transactions

select distinct(transaction_status)from indian_banking_transactions;
select transaction_type,
       unsuccessful_transactions,
	   successful_transactions
from
	(select e.transaction_type, 
	        count(e.transaction_id) as unsuccessful_transactions,
	        t.successful_transactions
     from indian_banking_transactions e
     join
         (select transaction_type, 
		         count(transaction_id) as successful_transactions
          from indian_banking_transactions
          where transaction_status = 'Success'
          group by transaction_type, transaction_status
		  ) as t
     on e.transaction_type =  t.transaction_type
     where e.transaction_status in ('Pending','Failed','Reversed')
     group by e.transaction_type, t.successful_transactions
	 ) as subquery
where unsuccessful_transactions > successful_transactions; 

/* Q5. Classification of customers based on their credit score, account balance,  
       EMI amount based on specific conditions.*/

select
case 
    when avg_credit_score > 885 and 
         avg_account_balance > 500000 and
		 avg_emi_amount < 5000 
	then 'Very Good'

	when avg_credit_score between 775 and 885 and 
         avg_account_balance between 100000 and 500000 and
		 avg_emi_amount between 5000 and 10000
	then 'Good'

	when avg_credit_score between 600 and 774 and 
         avg_account_balance between 25000 and 99999 and
		 avg_emi_amount between 10001 and 25000 
	then 'Moderate'

	when avg_credit_score between 445 and 599 and 
         avg_account_balance between 5000 and 24999 and
		 avg_emi_amount between 25001 and 50000 
	then 'Bad'

	when avg_credit_score between 300 and 444 and 
         avg_account_balance between 0 and 4999 and
		 avg_emi_amount > 50000 
	then 'Very Bad'
end as classification, 
       count(customer_id) as total_customers
from
(select customer_id, round((avg(credit_score)),0) as avg_credit_score,
                    round((avg(account_balance)),2) as avg_account_balance,
					round((avg(emi_amount)),2) as avg_emi_amount
from indian_banking_transactions
group by customer_id) as subquery
group by classification;
		 
-- Q6. Which transaction channel has the highest success rate and which has the highest failure rate?

select e.channel, 
       count(case when transaction_status = 'Success' then 1 end) as successful_transactions,
       count(case when transaction_status = 'Failed' then 1 end) as failed_transactions, 
	   t.total_transactions,
       round((count(case when transaction_status = 'Success' then 1 end) * 100.0/t.total_transactions),2) as success_rate,
       round((count(case when transaction_status = 'Failed' then 1 end) * 100.0/ t.total_transactions),2) as failure_rate,
       dense_rank() over(
	                    order by count(case when transaction_status = 'Success' then 1 end) * 100.0/t.total_transactions desc
						) as success_rate_rank,
       dense_rank() over(
	                    order by count(case when transaction_status = 'Failed' then 1 end) * 100.0/t.total_transactions desc
						) as failure_rate_rank
from indian_banking_transactions e
join
    (select channel, 
	        count(transaction_id) as total_transactions
     from indian_banking_transactions
     group by channel
	 ) as t
on e.channel = t.channel
group by e.channel, t.total_transactions;

/* Q7. For each state, find the percentage of fraud transaction and rank them. Also show whether states 
       with higher average credit scores have lower fraud percentages.*/

select state, 
       fraud_transactions, 
	   total_transactions, 
	   percentage, 
       dense_rank() over(order by percentage desc) as fraud_percentage,
	   average_credit_score,
	   dense_rank() over(order by average_credit_score desc) as credit_score_rank
from
    (select state, 
            count(case when is_fraud = 1 then 1 end) as fraud_transactions, 
	        count(transaction_id) as total_transactions,
	        round((count(case when is_fraud = 1 then 1 end) * 100.0/count(transaction_id)),2) as percentage,
	        round((avg(credit_score)),0) as average_credit_score
            from indian_banking_transactions
            group by state) as subquery;


/* Q8. In which time of the day most of the fraud transactions and unsuccessful transactions happen. Check whether both 
       fraud transactions and unsuccessful transactions happen the most at the same time of the day*/
 
select time_of_the_day, 
       fraud_transactions,
       dense_rank() over(order by fraud_transactions desc) as fraud_rank,
	   unsuccessful_transactions,
	   dense_rank() over(order by unsuccessful_transactions desc) as unsuccessful_transaction_rank
from
(select time_of_the_day, 
	    count(case when is_fraud = 1 then 1 end) as fraud_transactions,
	    count(case when transaction_status in ('Pending', 'Failed','Reversed') then 1 end) as unsuccessful_transactions
from  indian_banking_transactions
group by time_of_the_day) as subquery;

-- Q9. Is there a gradual increase in UPI transactions every year?
select 
      case 
	      when year_2019 < year_2020 and year_2020 < year_2021 and year_2021 < year_2022 and year_2022 < year_2023 
	  then 
          'There is an increase in UPI transactions every year'
      else 
	      'UPI transactions fluctuates every year'
end as classification
from
    (select
           count(case when transaction_year = 2019 then 1 end) as year_2019,
	       count(case when transaction_year = 2020 then 1 end) as year_2020,
	       count(case when transaction_year = 2021 then 1 end) as year_2021,
	       count(case when transaction_year = 2022 then 1 end) as year_2022,
	       count(case when transaction_year = 2023 then 1 end) as year_2023
     from indian_banking_transactions
     where transaction_type = 'UPI') as yearwise_UPI_transactions;

/* Q10. Which time of the day has the highest number of successful transactions and which time of the day 
        has highest number of unsuccessful transactions?*/
		
select time_of_the_day, 
       unsuccessful_transactions, 
	   unsuccessful_transactions_rank, 
       successful_transactions, 
	   successful_transactions_rank 
from
    (select e.time_of_the_day, 
	        count(e.transaction_id) as unsuccessful_transactions,
            dense_rank() over (order by count(e.transaction_id) desc ) as unsuccessful_transactions_rank,
            t.successful_transactions,
            dense_rank() over (order by t.successful_transactions desc ) as successful_transactions_rank
    from indian_banking_transactions e
    join
        (select time_of_the_day, 
                count(transaction_id) as successful_transactions
         from indian_banking_transactions
         where transaction_status = 'Success'
         group by time_of_the_day
	    ) as t
    on e.time_of_the_day = t.time_of_the_day
    where e.transaction_status in ('Pending','Failed','Reversed')
    group by e.time_of_the_day, t.successful_transactions
	) as subquery
where unsuccessful_transactions_rank = 1 
      or 
	  successful_transactions_rank = 1;

-- Q11. Show the top 3 months for each merchant category where the total transaction amount was the highest.
select  merchant_category, 
        transaction_month, 
		total_transactions, 
		total_amount, 
		total_amount_rank
from
    (select merchant_category, 
	        transaction_month, 
			count(transaction_id) as total_transactions, 
            sum(transaction_amount) as total_amount
            dense_rank() over(
			                  partition by merchant_category order by sum(transaction_amount) desc
							  ) as total_amount_rank
     from indian_banking_transactions
     group by merchant_category, transaction_month) as monthwise_transaction_amount
where total_amount_rank <= 3;

/* Q12. Classify channels into two groups — Physical (Branch, ATM, POS_Terminal) and Digital (Mobile_App, Web, API) 
        then for each state, find which group has higher fraud rate.*/

select state, 
       physical_transactions, 
	   digital_transactions, 
	   total_fraud_transactions,
       round((physical_transactions * 100.0/total_fraud_transactions),1) as physical_fraud_rate,
	   round((digital_transactions * 100.0/total_fraud_transactions),1) as digital_fraud_rate
from
    (select state,
            count(case when channel in ('Branch', 'ATM', 'POS_Terminal') and is_fraud = 1 then 1 end) as physical_transactions,
            count(case when channel in ('Mobile_App', 'Web', 'API') and is_fraud = 1 then 1 end) as digital_transactions,
	        count(case when is_fraud = 1 then 1 end) as total_fraud_transactions
     from indian_banking_transactions
     group by state) as subquery;
	 
       

