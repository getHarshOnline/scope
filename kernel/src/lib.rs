//! Which sources may an agent use, and are they still current when it acts?
//!
//! Scope's design starts with a snapshot and checks eligibility before retrieval.
//! It combines the results and explains their sources, age and omissions to
//! the caller. See `docs/maintainers/architecture.md` for the decisions shared
//! by the service, command line and bindings. This crate has no runtime yet.
