use async_graphql::{EmptySubscription, Object, Schema};
use bigdecimal::BigDecimal;

/// Root query of the GraphQL schema. Not relevant for the example, but the schema requires a query.
pub struct Query;

#[Object]
impl Query {
    async fn version(&self) -> String {
        "0.0.0".into()
    }
}


/// Root mutation of the GraphQL schema.
pub struct Mutation;

#[async_graphql::Object]
impl Mutation {
    /// This mutation takes a parameter of type [`BigDecimal`]. The internal handling of this,
    /// causes the error shown by the code in the [`main`] function.
    async fn create(&self, num: BigDecimal) -> BigDecimal {
        println!("input parameter: {num:?}");

        num
    }
}

/// Example mutation query number 1, which handles the decimal number correctly, because it is
/// passed as a string.
const M1: &str = r#"
mutation m1 {
    create(num: "0.1")
}
"#;

/// Example mutation query number 2, which causes an error, because the decimal number is passed
/// as a `Float` in GraphQL.
const M2: &str = r#"
mutation m2 {
    create(num: 0.1)
}
"#;


#[tokio::main]
async fn main() {
    let schema = Schema::new(Query, Mutation, EmptySubscription);

    let res = schema.execute(M1).await;
    println!("result         : {}\n", res.data);
    /*
    Output:
            input parameter: BigDecimal(sign=Plus, scale=1, digits=[1])
            result         : {create: "0.1"}
    */

    let res = schema.execute(M2).await;
    println!("result         : {}\n", res.data);
    /*
    Output:
            input parameter: BigDecimal(sign=Plus, scale=55, digits=[17916484995826447945, 17211816702119612817, 2938735877055718])
            result         : {create: "0.1000000000000000055511151231257827021181583404541015625"}
    */
}
